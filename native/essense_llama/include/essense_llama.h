// essenseOS — stable C ABI over llama.cpp.
//
// The Dart side of essenseOS binds to THIS header only, never to llama.h.
// The surface is deliberately tiny and uses only pointers and primitive
// types, so the Dart FFI bindings survive llama.cpp API churn: upgrading
// llama.cpp only ever requires recompiling this shim.

#ifndef ESSENSE_LLAMA_H
#define ESSENSE_LLAMA_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32) && defined(ESSENSE_LLAMA_BUILD)
#define ES_API __declspec(dllexport)
#elif defined(_WIN32)
#define ES_API __declspec(dllimport)
#else
#define ES_API __attribute__((visibility("default")))
#endif

// Opaque handle owning one loaded model + inference context.
typedef void *es_llama_t;

// Error codes returned by es_llama_begin / es_llama_next.
#define ES_LLAMA_OK 0
#define ES_LLAMA_ERR_INVALID_HANDLE -1
#define ES_LLAMA_ERR_TOKENIZE -2
#define ES_LLAMA_ERR_PROMPT_TOO_LONG -3
#define ES_LLAMA_ERR_DECODE -4
#define ES_LLAMA_ERR_BUFFER_TOO_SMALL -5
#define ES_LLAMA_ERR_NOT_GENERATING -6

// Loads the GGUF model at `model_path`.
//   n_ctx        context window in tokens (0 = model default)
//   n_gpu_layers layers offloaded to GPU (-1 = all, 0 = CPU only)
// Returns NULL on failure; es_llama_last_error() describes why.
ES_API es_llama_t es_llama_open(const char *model_path,
                                int32_t n_ctx,
                                int32_t n_gpu_layers);

// Starts a completion for `prompt` (already chat-templated by the caller).
// Resets any previous conversation state. `temperature <= 0` selects
// greedy decoding. Returns ES_LLAMA_OK or a negative error code.
ES_API int32_t es_llama_begin(es_llama_t handle,
                              const char *prompt,
                              float temperature,
                              float top_p,
                              uint32_t seed,
                              int32_t max_tokens);

// Produces the next piece of generated text as UTF-8 bytes in `buf`
// (no null terminator). Returns the number of bytes written, 0 when the
// generation is finished, or a negative error code. `buf_size` must be
// at least 256.
ES_API int32_t es_llama_next(es_llama_t handle, char *buf, int32_t buf_size);

// Aborts the in-flight completion, keeping the model loaded.
ES_API void es_llama_end(es_llama_t handle);

// Frees the context and model.
ES_API void es_llama_close(es_llama_t handle);

// Human-readable description of the most recent failure on this thread.
ES_API const char *es_llama_last_error(void);

#ifdef __cplusplus
}
#endif

#endif // ESSENSE_LLAMA_H
