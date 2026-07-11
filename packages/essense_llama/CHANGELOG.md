# Changelog

## 0.1.0

- Primeira versão extraída do essenseOS.
- `LlamaSession`: carga de GGUF e geração em streaming numa isolate
  dedicada, com decodificação UTF-8 incremental.
- `LlamaBindings`: FFI 1:1 contra o shim C de ABI estável
  (`essense_llama.h`); o `llama.h` nunca é bindado diretamente.
- Shim nativo (`native/essense_llama`) com CMake, buildando contra
  qualquer checkout/tag do llama.cpp.
- Smoke test E2E opt-in via `ESSENSE_SMOKE_MODEL`/`ESSENSE_SMOKE_LIB`.
