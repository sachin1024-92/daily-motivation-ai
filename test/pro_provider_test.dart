import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/providers/pro_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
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
}
