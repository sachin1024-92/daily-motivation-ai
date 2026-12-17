import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/services/share_service.dart';

const _unavailable = 'dev.fluttercommunity.plus/share/unavailable';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const service = SystemShareService();

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('the share sheet', () {
    // The phone's share sheet as the share plugin drives it: a request is
    // answered when the sheet closes, and a new request while one is waiting
    // answers the waiting one with "unavailable".
    late int opened;
    Completer<String>? waiting;

    setUp(() {
      opened = 0;
      waiting = null;
      messenger.setMockMethodCallHandler(channel, (call) {
        opened++;
        waiting?.complete(_unavailable);
        return (waiting = Completer<String>()).future;
      });
    });

    /// The person picks an app from the sheet.
    void pick() {
      waiting!.complete('com.example.messages');
      waiting = null;
    }

    test('two quick taps open one sheet and report no failure', () async {
      final first = service.share(text: 'A 6-day streak');
      final second = service.share(text: 'A 6-day streak');
      await pumpEventQueue();
      expect(opened, 1);

      pick();
      expect(await first, isTrue);
      expect(await second, isTrue);
    });

    test('sharing works again once the sheet has closed', () async {
      final first = service.share(text: 'one');
      await pumpEventQueue();
      pick();
      expect(await first, isTrue);

      final again = service.share(text: 'two');
      await pumpEventQueue();
      expect(opened, 2);
      pick();
      expect(await again, isTrue);
    });

    test('a request the phone never answers does not switch sharing off',
        () async {
      const impatient = SystemShareService(settle: Duration(milliseconds: 30));
      final lost = impatient.share(text: 'one');
      await pumpEventQueue();
      expect(opened, 1);

      // No answer comes. A little later the person tries again.
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final again = impatient.share(text: 'two');
      await pumpEventQueue();
      expect(opened, 2);
      pick();
      expect(await again, isTrue);
      // The plugin gives up on the first request when the second arrives.
      expect(await lost, isFalse);

      // And the request that was lost does not hold back the one after.
      final third = impatient.share(text: 'three');
      await pumpEventQueue();
      expect(opened, 3);
      pick();
      expect(await third, isTrue);
    });
  });

  test('a sheet that cannot be opened is reported, and can be tried again',
      () async {
    var answer = _unavailable;
    messenger.setMockMethodCallHandler(channel, (call) async => answer);
    expect(await service.share(text: 'one'), isFalse);

    answer = 'com.example.messages';
    expect(await service.share(text: 'two'), isTrue);
  });

  test('a failing share plugin is reported, and can be tried again', () async {
    var fails = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (fails) throw PlatformException(code: 'error');
      return 'com.example.messages';
    });
    expect(await service.share(text: 'one'), isFalse);

    fails = false;
    expect(await service.share(text: 'two'), isTrue);
  });
}
