import 'package:flutter_test/flutter_test.dart';
import 'package:quanta_app/domain/models/chat_message.dart';

void main() {
  test('should keep the original answer through the chat archive', () {
    const message = ChatMessage(
      id: 'a-1',
      role: ChatRole.assistant,
      text: '해시맵은 키를 저장합니다.',
      originalText: 'A hash map stores keys.',
    );

    final restored = ChatMessage.fromJson(message.toJson());

    expect(restored.originalText, 'A hash map stores keys.');
  });
}
