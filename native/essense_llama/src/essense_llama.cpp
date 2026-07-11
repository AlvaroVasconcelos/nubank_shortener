#include "essense_llama.h"

#include "llama.h"

#include <cstring>
#include <mutex>
#include <string>
#include <vector>

namespace {

thread_local std::string g_last_error;

void set_error(const std::string &message) { g_last_error = message; }

void ensure_backend() {
    static std::once_flag once;
    std::call_once(once, [] { llama_backend_init(); });
}

struct es_llama_state {
    llama_model *model = nullptr;
    llama_context *ctx = nullptr;
    const llama_vocab *vocab = nullptr;
    llama_sampler *sampler = nullptr;
    int32_t n_generated = 0;
    int32_t max_tokens = 0;
    bool generating = false;
};

es_llama_state *as_state(es_llama_t handle) {
    return static_cast<es_llama_state *>(handle);
}

void reset_sampler(es_llama_state *state) {
    if (state->sampler != nullptr) {
        llama_sampler_free(state->sampler);
        state->sampler = nullptr;
    }
}

} // namespace

extern "C" {

ES_API es_llama_t es_llama_open(const char *model_path,
                                int32_t n_ctx,
                                int32_t n_gpu_layers) {
    ensure_backend();

    llama_model_params model_params = llama_model_default_params();
    model_params.n_gpu_layers = n_gpu_layers;

    llama_model *model = llama_model_load_from_file(model_path, model_params);
    if (model == nullptr) {
        set_error(std::string("failed to load model: ") + model_path);
        return nullptr;
    }

    llama_context_params ctx_params = llama_context_default_params();
    ctx_params.n_ctx = n_ctx < 0 ? 0 : static_cast<uint32_t>(n_ctx);

    llama_context *ctx = llama_init_from_model(model, ctx_params);
    if (ctx == nullptr) {
        llama_model_free(model);
        set_error("failed to create llama context");
        return nullptr;
    }

    auto *state = new es_llama_state();
    state->model = model;
    state->ctx = ctx;
    state->vocab = llama_model_get_vocab(model);
    return state;
}

ES_API int32_t es_llama_begin(es_llama_t handle,
                              const char *prompt,
                              float temperature,
                              float top_p,
                              uint32_t seed,
                              int32_t max_tokens) {
    es_llama_state *state = as_state(handle);
    if (state == nullptr || prompt == nullptr) {
        set_error("invalid handle or prompt");
        return ES_LLAMA_ERR_INVALID_HANDLE;
    }

    // Drop the previous conversation: every es_llama_begin starts from a
    // fresh context (the caller re-sends the full templated transcript).
    llama_memory_clear(llama_get_memory(state->ctx), true);
    reset_sampler(state);
    state->generating = false;
    state->n_generated = 0;
    state->max_tokens = max_tokens;

    const int32_t prompt_len = static_cast<int32_t>(std::strlen(prompt));
    const int32_t n_tokens_max =
        -llama_tokenize(state->vocab, prompt, prompt_len, nullptr, 0,
                        /*add_special=*/true, /*parse_special=*/true);
    if (n_tokens_max <= 0) {
        set_error("failed to size prompt tokenization");
        return ES_LLAMA_ERR_TOKENIZE;
    }

    std::vector<llama_token> tokens(static_cast<size_t>(n_tokens_max));
    const int32_t n_tokens = llama_tokenize(
        state->vocab, prompt, prompt_len, tokens.data(), n_tokens_max,
        /*add_special=*/true, /*parse_special=*/true);
    if (n_tokens <= 0) {
        set_error("failed to tokenize prompt");
        return ES_LLAMA_ERR_TOKENIZE;
    }
    tokens.resize(static_cast<size_t>(n_tokens));

    const uint32_t n_ctx = llama_n_ctx(state->ctx);
    if (static_cast<uint32_t>(n_tokens) + 8 > n_ctx) {
        set_error("prompt does not fit the context window");
        return ES_LLAMA_ERR_PROMPT_TOO_LONG;
    }

    // Feed the prompt in n_batch-sized slices.
    const int32_t batch_size = 512;
    for (int32_t start = 0; start < n_tokens; start += batch_size) {
        const int32_t count = std::min(batch_size, n_tokens - start);
        llama_batch batch = llama_batch_get_one(tokens.data() + start, count);
        if (llama_decode(state->ctx, batch) != 0) {
            set_error("llama_decode failed while ingesting the prompt");
            return ES_LLAMA_ERR_DECODE;
        }
    }

    llama_sampler *sampler =
        llama_sampler_chain_init(llama_sampler_chain_default_params());
    if (temperature <= 0.0f) {
        llama_sampler_chain_add(sampler, llama_sampler_init_greedy());
    } else {
        llama_sampler_chain_add(sampler, llama_sampler_init_top_p(top_p, 1));
        llama_sampler_chain_add(sampler, llama_sampler_init_temp(temperature));
        llama_sampler_chain_add(sampler, llama_sampler_init_dist(seed));
    }

    state->sampler = sampler;
    state->generating = true;
    return ES_LLAMA_OK;
}

ES_API int32_t es_llama_next(es_llama_t handle, char *buf, int32_t buf_size) {
    es_llama_state *state = as_state(handle);
    if (state == nullptr || buf == nullptr) {
        set_error("invalid handle or buffer");
        return ES_LLAMA_ERR_INVALID_HANDLE;
    }
    if (!state->generating) {
        set_error("es_llama_next called without an active es_llama_begin");
        return ES_LLAMA_ERR_NOT_GENERATING;
    }
    if (buf_size < 256) {
        set_error("buffer must be at least 256 bytes");
        return ES_LLAMA_ERR_BUFFER_TOO_SMALL;
    }
    if (state->max_tokens > 0 && state->n_generated >= state->max_tokens) {
        state->generating = false;
        return 0;
    }

    llama_token token = llama_sampler_sample(state->sampler, state->ctx, -1);
    if (llama_vocab_is_eog(state->vocab, token)) {
        state->generating = false;
        return 0;
    }

    const int32_t piece_len = llama_token_to_piece(
        state->vocab, token, buf, buf_size, /*lstrip=*/0, /*special=*/false);
    if (piece_len < 0) {
        set_error("token piece does not fit the buffer");
        state->generating = false;
        return ES_LLAMA_ERR_BUFFER_TOO_SMALL;
    }

    llama_batch batch = llama_batch_get_one(&token, 1);
    if (llama_decode(state->ctx, batch) != 0) {
        set_error("llama_decode failed during generation");
        state->generating = false;
        return ES_LLAMA_ERR_DECODE;
    }

    state->n_generated += 1;
    return piece_len;
}

ES_API void es_llama_end(es_llama_t handle) {
    es_llama_state *state = as_state(handle);
    if (state == nullptr) {
        return;
    }
    state->generating = false;
    reset_sampler(state);
}

ES_API void es_llama_close(es_llama_t handle) {
    es_llama_state *state = as_state(handle);
    if (state == nullptr) {
        return;
    }
    reset_sampler(state);
    if (state->ctx != nullptr) {
        llama_free(state->ctx);
    }
    if (state->model != nullptr) {
        llama_model_free(state->model);
    }
    delete state;
}

ES_API const char *es_llama_last_error(void) { return g_last_error.c_str(); }

} // extern "C"
