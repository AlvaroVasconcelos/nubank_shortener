import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/prompt_template.dart';

void main() {
  test(
    'ChatMlTemplate renders the transcript and opens the assistant turn',
    () {
      const template = ChatMlTemplate();
      final prompt = template.render(const [
        LlmMessage.system('seja breve'),
        LlmMessage.user('oi'),
        LlmMessage.assistant('olá!'),
        LlmMessage.user('tudo bem?'),
      ]);

      expect(prompt, '''
<|im_start|>system
seja breve<|im_end|>
<|im_start|>user
oi<|im_end|>
<|im_start|>assistant
olá!<|im_end|>
<|im_start|>user
tudo bem?<|im_end|>
<|im_start|>assistant
''');
    },
  );
}
