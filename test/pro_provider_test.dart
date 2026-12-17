import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  // AppLifecycleListener in proSyncProvider needs a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('not Pro on a fresh install with no purchase', () async {
    SharedPreferences.setMockInitialValues({});
    final pro = ProNotifier(FakeProStore(owned: false));
    await pro.ready;
    expect(pro.state, isFalse);
    pro.dispose();
  });

  test('the store saying "owned" unlocks Pro and is remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final pro = ProNotifier(FakeProStore(owned: true));
    await pro.ready;
    expect(pro.state, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('proEntitled'), isTrue);
    pro.dispose();
  });

  test('Pro keeps working when the store cannot be reached', () async {
    SharedPreferences.setMockInitialValues({'proEntitled': true});
    final pro = ProNotifier(FakeProStore(owned: null));
    await pro.ready;
    expect(pro.state, isTrue);
    expect(await pro.refresh(), isNull);
    expect(pro.state, isTrue);
    pro.dispose();
  });

  test('a lapsed subscription turns Pro off', () async {
    SharedPreferences.setMockInitialValues({'proEntitled': true});
    final pro = ProNotifier(FakeProStore(owned: false));
    await pro.ready;
    expect(pro.state, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('proEntitled'), isFalse);
    pro.dispose();
  });

  test('a completed purchase unlocks Pro straight away', () async {
    SharedPreferences.setMockInitialValues({});
    final store = FakeProStore(owned: false);
    final pro = ProNotifier(store);
    await pro.ready;
    store.emit(true);
    await Future<void>.delayed(Duration.zero);
    expect(pro.state, isTrue);
    pro.dispose();
  });

  test('two checks at the same moment ask the store once', () async {
    SharedPreferences.setMockInitialValues({});
    final store = FakeProStore(owned: true);
    final pro = ProNotifier(store);
    await pro.ready;
    expect(store.restores, 1);

    final answers = await Future.wait([pro.refresh(), pro.refresh()]);
    expect(answers, [true, true]);
    expect(store.restores, 2);

    // The next one asks again.
    await pro.refresh();
    expect(store.restores, 3);
    pro.dispose();
  });

  group('on return to the app', () {
    void comeBack() {
      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    test('a subscription that ended meanwhile turns Pro off', () async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: true);
      final container = ProviderContainer(
          overrides: [proStoreProvider.overrideWithValue(store)]);
      container.read(proSyncProvider);
      await container.read(proProvider.notifier).ready;
      expect(container.read(proProvider), isTrue);

      store.owned = false;
      comeBack();
      await pumpEventQueue();

      expect(store.restores, 2);
      expect(container.read(proProvider), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('proEntitled'), isFalse);
      container.dispose();
    });

    test('Pro bought elsewhere meanwhile is picked up', () async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: false);
      final container = ProviderContainer(
          overrides: [proStoreProvider.overrideWithValue(store)]);
      container.read(proSyncProvider);
      await container.read(proProvider.notifier).ready;
      expect(container.read(proProvider), isFalse);

      store.owned = true;
      comeBack();
      await pumpEventQueue();
      expect(container.read(proProvider), isTrue);
      container.dispose();
    });

    test('Pro stays when the store cannot be reached', () async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: true);
      final container = ProviderContainer(
          overrides: [proStoreProvider.overrideWithValue(store)]);
      container.read(proSyncProvider);
      await container.read(proProvider.notifier).ready;

      store.owned = null;
      comeBack();
      await pumpEventQueue();
      expect(store.restores, 2);
      expect(container.read(proProvider), isTrue);
      container.dispose();
    });

    test('nothing is asked once the app has gone', () async {
      SharedPreferences.setMockInitialValues({});
      final store = FakeProStore(owned: true);
      final container = ProviderContainer(
          overrides: [proStoreProvider.overrideWithValue(store)]);
      container.read(proSyncProvider);
      await container.read(proProvider.notifier).ready;
      container.dispose();

      comeBack();
      await pumpEventQueue();
      expect(store.restores, 1);
    });
  });
}
