# essense_llama

llama.cpp embutido para Dart e Flutter, com uma diferença arquitetural
importante em relação aos bindings existentes na comunidade
(`llama_cpp_dart`, `fllama`, `llama_sdk`, ...): **o Dart nunca binda o
`llama.h` diretamente**.

A API C do llama.cpp muda o tempo todo — funções renomeadas, structs
passadas por valor cujo layout varia entre releases. Bindings diretos
quebram silenciosamente (ou com segfault) a cada upgrade. Aqui, o FFI
aponta para um shim C próprio de ABI estável (`essense_llama.h`) com
meia dúzia de funções usando só ponteiros e tipos primitivos:

```text
Dart (LlamaSession / LlamaBindings)
        │  FFI — ABI estável, nunca muda
libessense_llama (shim C/C++)
        │  API do llama.cpp — muda à vontade
llama.cpp ──► modelo GGUF
```

Atualizar o llama.cpp = recompilar o shim. Zero mudanças em Dart.

## Características

- **Dart puro** (sem dependência de Flutter): funciona em CLI, server e
  apps Flutter.
- **Isolate dedicada**: o loop de geração é FFI bloqueante; a
  `LlamaSession` o roda fora da isolate chamadora, então a UI nunca
  trava.
- **Streaming UTF-8 correto**: tokens chegam como bytes e são
  decodificados incrementalmente — um emoji cortado ao meio entre dois
  tokens não corrompe a saída.
- **Agnóstico de chat**: a sessão recebe o prompt final; o template de
  conversa (ChatML etc.) é responsabilidade de quem chama.

## Uso

```dart
import 'package:essense_llama/essense_llama.dart';

final session = LlamaSession(
  LlamaConfig(
    modelPath: '/modelos/qwen2.5-1.5b-instruct-q4_k_m.gguf',
    libraryPath: '/caminho/libessense_llama.so',
    gpuLayers: -1, // tudo na GPU; 0 = só CPU
  ),
);

await session.load();
await for (final piece in session.generate(
  prompt,
  params: const LlamaSamplingParams(temperature: 0.7, maxTokens: 512),
)) {
  stdout.write(piece);
}
await session.dispose();
```

## Compilando o shim nativo

Veja [native/essense_llama/README.md](native/essense_llama/README.md).
Resumo:

```sh
cmake -S native/essense_llama -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

## Testes

```sh
dart test                       # unidades (o smoke é pulado sem modelo)

ESSENSE_SMOKE_MODEL=/caminho/modelo.gguf \
ESSENSE_SMOKE_LIB=/caminho/libessense_llama.so \
dart test                       # inclui o smoke E2E do stack nativo
```

Qualquer GGUF serve para o smoke test — inclusive um modelo minúsculo de
pesos aleatórios — porque as asserções cobrem a mecânica, não a
qualidade do texto.
