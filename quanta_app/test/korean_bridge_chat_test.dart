import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:quanta_app/data/services/llama_client.dart';
import 'package:quanta_app/data/services/native_engine.dart';
import 'package:quanta_app/data/services/prefs_store.dart';
import 'package:quanta_app/domain/models/chat_message.dart';
import 'package:quanta_app/domain/models/chat_settings.dart';
import 'package:quanta_app/domain/models/exposure_policy.dart';
import 'package:quanta_app/main.dart';
import 'package:quanta_app/ui/features/chat/chat_view_model.dart';

class _Prefs extends PrefsStore {
  _Prefs(this._stored);
  ChatSettings _stored;

  @override
  Future<ChatSettings> load() async => _stored;

  @override
  Future<void> save(ChatSettings settings) async => _stored = settings;
}

class _EnglishOnlyClient extends LlamaClient {
  final prompts = <List<dynamic>>[];

  @override
  Future<LlamaCapabilities?> fetchLlamaCapabilities(
    ExposurePolicy policy,
    String apiKey,
  ) async => const LlamaCapabilities(vision: false);

  @override
  Future<List<ServedModel>> fetchModels(
    ExposurePolicy policy,
    String apiKey, {
    Duration timeout = const Duration(seconds: 6),
  }) async => [ServedModel(id: 'quanta-local')];

  @override
  Stream<ChatStreamEvent> streamCompletion({
    required ExposurePolicy policy,
    required String apiKey,
    required Map<String, dynamic> body,
    required http.Client requestClient,
  }) async* {
    prompts.add(body['messages'] as List<dynamic>);
    yield const ChatStreamEvent(contentDelta: 'A hash map stores keys.');
  }
}

const _dictionary = {
  '해시맵 설명해 줘': 'Explain a hash map.',
  'A hash map stores keys.': '해시맵은 키를 저장합니다.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/korean-bridge');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;
  final translations = <String>[];

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    directory = await Directory.systemTemp.createTemp('quanta-ko-test-');
    translations.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'available':
          return true;
        case 'chatDirectory':
          return directory.path;
        case 'list':
          return [];
        case 'start':
          return {'port': 8000, 'key': 'local'};
        case 'status':
          return {'running': true};
        case 'memory':
          return {'available': 1, 'total': 1, 'loaded': true, 'optimized': true};
        case 'translate':
          final args = call.arguments as Map;
          translations.add('${args['from']}>${args['to']}');
          return [
            for (final text in (args['texts'] as List).cast<String>())
              _dictionary[text] ?? text,
          ];
      }
      return null;
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
    await directory.delete(recursive: true);
  });

  Future<ChatViewModel> loadedViewModel(LlamaClient client) async {
    final vm = ChatViewModel(
      client: client,
      prefsStore: _Prefs(const ChatSettings(useEmbedded: true, think: false)),
      nativeEngine: NativeEngine(channel: channel),
    );
    await vm.init();
    await vm.loadModel(
      const LocalModel(id: 'm', name: 'm', bytes: 1, isProjector: false, parts: 1),
    );
    return vm;
  }

  test(
    'should send the English translation to the engine and show the Korean answer',
    () async {
      final client = _EnglishOnlyClient();
      final vm = await loadedViewModel(client);
      addTearDown(vm.dispose);

      expect(await vm.sendMessage('해시맵 설명해 줘'), true);

      expect(client.prompts.last, [
        {'role': 'user', 'content': 'Explain a hash map.'},
      ]);
      expect(vm.messages.first.text, '해시맵 설명해 줘');
      expect(vm.messages.last.role, ChatRole.assistant);
      expect(vm.messages.last.text, '해시맵은 키를 저장합니다.');
      expect(translations, ['ko>en', 'en>ko']);
    },
  );

  test('should leave English prompts untranslated', () async {
    final client = _EnglishOnlyClient();
    final vm = await loadedViewModel(client);
    addTearDown(vm.dispose);

    expect(await vm.sendMessage('Explain a hash map.'), true);

    expect(translations, isEmpty);
    expect(vm.messages.last.text, 'A hash map stores keys.');
  });

  test('should report a failed translation without sending Korean to the engine', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'available':
          return true;
        case 'chatDirectory':
          return directory.path;
        case 'list':
          return [];
        case 'start':
          return {'port': 8000, 'key': 'local'};
        case 'status':
          return {'running': true};
        case 'memory':
          return {'available': 1, 'total': 1, 'loaded': true, 'optimized': true};
        case 'translate':
          throw PlatformException(code: 'translate', message: 'model download failed');
      }
      return null;
    });
    final client = _EnglishOnlyClient();
    final vm = await loadedViewModel(client);
    addTearDown(vm.dispose);

    expect(await vm.sendMessage('해시맵 설명해 줘'), true);

    expect(client.prompts, isEmpty);
    expect(vm.messages.last.isError, isTrue);
    expect(vm.messages.last.text, contains('model download failed'));
    expect(vm.isGenerating, isFalse);
  });

  test('should keep the English original of a translated answer', () async {
    final vm = await loadedViewModel(_EnglishOnlyClient());
    addTearDown(vm.dispose);

    await vm.sendMessage('해시맵 설명해 줘');

    expect(vm.messages.last.originalText, 'A hash map stores keys.');
  });

  test('should switch a translated answer between English and Korean', () async {
    final vm = await loadedViewModel(_EnglishOnlyClient());
    addTearDown(vm.dispose);
    await vm.sendMessage('해시맵 설명해 줘');
    final id = vm.messages.last.id;

    vm.toggleOriginal(id);
    expect(vm.messages.last.displayText, 'A hash map stores keys.');

    vm.toggleOriginal(id);
    expect(vm.messages.last.displayText, '해시맵은 키를 저장합니다.');
  });

  testWidgets('should show the English original when the reader taps 원문 보기', (
    tester,
  ) async {
    final vm = (await tester.runAsync(() async {
      final vm = await loadedViewModel(_EnglishOnlyClient());
      await vm.sendMessage('해시맵 설명해 줘');
      return vm;
    }))!;
    await tester.pumpWidget(QuantaApp(viewModel: vm));
    await tester.pumpAndSettle();
    final korean = find.textContaining('해시맵은 키를 저장합니다.', findRichText: true);
    final english = find.textContaining('A hash map stores keys.', findRichText: true);
    expect(korean, findsOneWidget);

    await tester.tap(find.text('원문 보기'));
    await tester.pumpAndSettle();
    expect(english, findsOneWidget);
    expect(korean, findsNothing);

    await tester.tap(find.text('번역 보기'));
    await tester.pumpAndSettle();
    expect(korean, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    vm.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

}
