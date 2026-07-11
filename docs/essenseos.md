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
- **`LlamaCppEngine`** roda o llama.cpp embutido no processo. É um adapter
  fino sobre a `LlamaSession` do package **`essense_llama`**
  (`packages/essense_llama/`): template de chat e tipos do essenseOS deste
  lado, isolate + streaming nativo do lado do package.
- **`ScriptedLlmEngine`** devolve respostas roteirizadas com streaming
  simulado — mantém demo e testes determinísticos e sem download de modelo.
- **`PromptTemplate`** (`ChatMlTemplate` por padrão) converte o transcript em
  prompt de completion; é plugável porque cada GGUF tem seu markup de chat.

### 2. Package `essense_llama` — `packages/essense_llama/`

llama.cpp embutido para Dart, como package standalone (candidato a
publicação no pub.dev). Traz a `LlamaSession` (isolate dedicada, streaming
com decodificação UTF-8 incremental e tolerante a bytes inválidos) e o shim
nativo de C ABI estável (`open/begin/next/end/close`) — o Dart nunca vê
`llama.h`; upgrade do llama.cpp é só recompilar o shim. Detalhes no
[README do package](../packages/essense_llama/README.md) e no
[README do shim](../packages/essense_llama/native/essense_llama/README.md).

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

### 4. Memória do usuário — `lib/essenseos/memory/`

O essenseOS **aprende o que o usuário gosta** e usa isso em toda tela gerada.
Tudo 100% on-device — nada sai do aparelho.

- **`UserMemory`**: o perfil. Combina *fatos* destilados pelo modelo
  ("prefere tom informal", "usa timers de estudo") com *sinais
  determinísticos* coletados pelo shell (contagem de ações, intents
  recentes). Serializável, com limites (`maxFacts`, `maxRecentIntents`)
  para caber no contexto de modelos pequenos.
- **`MemoryStore`**: persistência (`SharedPreferencesMemoryStore` em
  produção, `InMemoryMemoryStore` em testes).
- **`LlmMemoryLearner`**: a cada N interações, o próprio LLM local recebe o
  perfil atual + as últimas mensagens do usuário e reescreve a lista de
  fatos (`{"facts": [...]}`). Roda em background (fire-and-forget) e é
  best-effort: saída inválida ou falha do modelo nunca derruba o shell —
  os fatos anteriores ficam.
- **`UserMemoryService`**: amarra tudo (registro, cadência de aprendizado,
  persistência) e gera a seção de perfil que é **anexada ao system prompt**
  — é assim que o modelo personaliza layout, sugestões, conteúdo e tom.

O intent sintético de boot não é registrado como sinal de uso, para não
poluir o perfil.

### 5. Shell — `lib/essenseos/shell/`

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
