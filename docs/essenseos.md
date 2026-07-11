# essenseOS

Um "sistema operacional" cuja interface inteira é **gerada por um LLM local**
(GenUI). O usuário diz o que quer em linguagem natural; o modelo responde com
uma descrição declarativa de tela em JSON; o essenseOS renderiza essa tela em
widgets Flutter reais; cada interação volta ao modelo como evento estruturado
— e a próxima tela nasce daí.

```text
┌────────────────────────────────────────────────────────────┐
│                       EssenseHomePage                      │
│   barra de intenção ("o que você quer fazer?") + surface   │
└──────────────┬─────────────────────────────▲───────────────┘
               │ intent / GenUiAction        │ GenUiDocument
┌──────────────▼─────────────────────────────┴───────────────┐
│                  EssenseShellController                    │
│   histórico de conversa · system prompt · loop de geração  │
└──────────────┬─────────────────────────────▲───────────────┘
               │ LlmRequest                  │ GenUiParser
┌──────────────▼──────────────┐   ┌──────────┴───────────────┐
│          LlmEngine          │   │         GenUI            │
│  (abstração de LLM local)   │   │  JSON → nós → widgets    │
├─────────────────────────────┤   └──────────────────────────┘
│ LlamaCppEngine │ Scripted   │
│ (FFI + isolate)│ LlmEngine  │
└───────┬────────┴────────────┘
        │ ABI estável (essense_llama.h)
┌───────▼─────────────────────┐
│  libessense_llama (C/C++)   │──► llama.cpp ──► modelo GGUF
└─────────────────────────────┘
```

## Camadas

### 1. Camada LLM — `lib/essenseos/llm/`

- **`LlmEngine`** é a costura central: `load()`, `generate(LlmRequest) →
  Stream<String>`, `dispose()`. O shell só conhece essa interface.
- **`LlamaCppEngine`** roda o llama.cpp embutido no processo. Todo o estado
  nativo vive numa **isolate worker** dedicada (o loop de geração é FFI
  bloqueante e não pode travar a UI). Os pedaços de texto voltam como *bytes*
  e são decodificados com `utf8.decoder` em streaming, porque um token pode
  cortar um caractere multi-byte no meio.
- **`ScriptedLlmEngine`** devolve respostas roteirizadas com streaming
  simulado — mantém demo e testes determinísticos e sem download de modelo.
- **`PromptTemplate`** (`ChatMlTemplate` por padrão) converte o transcript em
  prompt de completion; é plugável porque cada GGUF tem seu markup de chat.

### 2. Shim nativo — `native/essense_llama/`

C ABI mínima e estável sobre o llama.cpp (`open/begin/next/end/close`).
O Dart nunca vê `llama.h`; upgrades do llama.cpp são só recompilar o shim.
Detalhes e instruções de build no [README do shim](../native/essense_llama/README.md).

### 3. GenUI — `lib/essenseos/genui/`

- **DSL**: `{"type": "screen", "title": ..., "root": <componente>}`.
  Vocabulário v1: `column`, `row`, `card`, `list`, `listTile`, `text`,
  `icon`, `button`, `textField`, `switch`, `spacer`, `progress`.
- **`GenUiParser`** extrai o primeiro objeto JSON válido da resposta (modelos
  locais adoram embrulhar JSON em prosa e code fences) e monta o
  `GenUiDocument`.
- **`GenUiSurface`** renderiza a árvore. Componente desconhecido vira um
  placeholder visível — erro do modelo não pode derrubar o sistema. O estado
  dos inputs (`textField`, `switch`) vive na surface, keyed por `id`, e é
  anexado a toda `GenUiAction` disparada.

### 4. Shell — `lib/essenseos/shell/`

- **`EssenseShellController`** orquestra o loop: intenção → prompt (system +
  histórico) → stream do engine → parse → nova tela; ações do usuário viram
  eventos JSON (`{"event": "action", "name": ..., "inputs": {...}}`) na
  conversa. Histórico com limite configurável; falha de parse vira estado de
  erro com retry (a mensagem do usuário fica preservada).
- **`essenseSystemPrompt`** é o contrato da DSL entregue ao modelo.
- **`EssenseHomePage`** é o "desktop": a surface gerada + a barra de comando.

## Rodando

Demo sem modelo (engine roteirizada, pipeline completo):

```sh
flutter run -t lib/main_essenseos.dart
```

Com modelo real (compile o shim antes — veja o README do shim):

```sh
flutter run -t lib/main_essenseos.dart \
  --dart-define=ESSENSE_MODEL=/modelos/qwen2.5-1.5b-instruct-q4_k_m.gguf \
  --dart-define=ESSENSE_LLAMA_LIB=/caminho/libessense_llama.so
```

Modelos sugeridos para começar (ChatML): Qwen2.5-1.5B/3B-Instruct,
SmolLM2-1.7B-Instruct.

Testes:

```sh
flutter test test/essenseos            # unit + widget (sem nativo)

ESSENSE_SMOKE_MODEL=... ESSENSE_SMOKE_LIB=... \
flutter test test/essenseos/llm/llama_cpp   # smoke E2E do stack nativo
```

## Estado atual e próximos passos

Feito neste milestone:

- [x] Abstração `LlmEngine` com streaming + engine roteirizada
- [x] Shim C estável + bindings FFI + isolate worker (validado E2E com GGUF)
- [x] DSL GenUI v1, parser tolerante e renderer com fallback
- [x] Shell com loop intenção→tela→ação→tela e demo navegável

Próximos candidatos:

- [ ] Cancelamento de geração em andamento (hoje `maxTokens` limita)
- [ ] Streaming de UI parcial (renderizar enquanto o JSON chega)
- [ ] Ferramentas/ações de sistema reais (notas persistidas, timers de
      verdade) expostas ao modelo como tools
- [ ] Cache de prefixo de prompt no shim (reaproveitar o system prompt entre
      turnos em vez de reprocessar)
- [ ] Empacotamento do `.so`/`.dylib` nos bundles por plataforma
- [ ] Grammar/GBNF para forçar JSON válido na saída do modelo
