# essense_llama — shim nativo do essenseOS sobre o llama.cpp

Biblioteca C com ABI estável que embute o [llama.cpp](https://github.com/ggml-org/llama.cpp)
no essenseOS. O lado Dart (`lib/essenseos/llm/llama_cpp/`) faz FFI **apenas**
contra `include/essense_llama.h` — nunca contra `llama.h` — então atualizar o
llama.cpp exige só recompilar este shim, sem tocar nos bindings Dart.

## API

| Função | Papel |
| --- | --- |
| `es_llama_open(model_path, n_ctx, n_gpu_layers)` | carrega o GGUF e cria o contexto |
| `es_llama_begin(h, prompt, temp, top_p, seed, max_tokens)` | inicia uma geração (reseta o contexto anterior) |
| `es_llama_next(h, buf, buf_size)` | próximo pedaço de texto em UTF-8; `0` = fim, `<0` = erro |
| `es_llama_end(h)` | aborta a geração corrente |
| `es_llama_close(h)` | libera contexto e modelo |
| `es_llama_last_error()` | descrição do último erro na thread |

Só ponteiros e tipos primitivos atravessam a fronteira — nenhuma struct por
valor — para blindar os bindings contra mudanças de ABI do llama.cpp.

## Build

Requer CMake ≥ 3.14 e um toolchain C++17.

```sh
# baixando o llama.cpp automaticamente (FetchContent)
cmake -S native/essense_llama -B build/essense_llama -DCMAKE_BUILD_TYPE=Release
cmake --build build/essense_llama

# ou apontando para um checkout existente do llama.cpp
cmake -S native/essense_llama -B build/essense_llama \
  -DLLAMA_CPP_SOURCE_DIR=/caminho/para/llama.cpp \
  -DCMAKE_BUILD_TYPE=Release
cmake --build build/essense_llama
```

Sai `libessense_llama.so` (Linux), `.dylib` (macOS) ou `.dll` (Windows).
Para builds reprodutíveis, fixe uma tag: `-DLLAMA_CPP_GIT_TAG=<tag bXXXX>`.
Para GPU, passe as flags do próprio llama.cpp (ex.: `-DGGML_METAL=ON`,
`-DGGML_CUDA=ON`) na configuração.

## Smoke test

Com a lib compilada e qualquer GGUF em mãos:

```sh
ESSENSE_SMOKE_MODEL=/caminho/modelo.gguf \
ESSENSE_SMOKE_LIB=build/essense_llama/libessense_llama.so \
flutter test test/essenseos/llm/llama_cpp
```
