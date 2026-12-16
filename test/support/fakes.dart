import 'dart:async';
import 'dart:typed_data';

import 'package:momentum/services/coach_router.dart';
import 'package:momentum/services/focus_notifications.dart';
import 'package:momentum/services/home_widget_bridge.dart';
import 'package:momentum/services/on_device_ai.dart';
import 'package:momentum/services/pro_store.dart';
import 'package:momentum/services/share_service.dart';

class FakeOnDeviceAi implements OnDeviceAi {
  FakeOnDeviceAi({this.current = OnDeviceAiStatus.available, this.answer});

  OnDeviceAiStatus current;
  String? answer;
  bool downloadSucceeds = true;
  final prompts = <String>[];
  final systems = <String>[];

  @override
  Future<OnDeviceAiStatus> status() async => current;

  @override
  Future<bool> download() async {
    if (downloadSucceeds) current = OnDeviceAiStatus.available;
    return downloadSucceeds;
  }

  @override
  Future<String?> generate(
      {required String system, required String prompt}) async {
    systems.add(system);
    prompts.add(prompt);
    return answer;
  }
}

class FakeQuota implements CoachQuota {
  FakeQuota(this.left);

  int left;

  @override
  Future<bool> hasLeft() async => left > 0;

  @override
  Future<void> use() async => left--;
}

class FakeProStore implements ProStore {
  FakeProStore({this.owned, this.plans = const []});

  /// What a restore reports; null means the store cannot be reached.
  bool? owned;

  /// How many times the store has been asked what the account owns.
  int restores = 0;
  List<ProOffer> plans;
  bool buyOpens = true;
  final bought = <String>[];
  final _entitlement = StreamController<bool>.broadcast();

  void emit(bool value) => _entitlement.add(value);

  @override
  Stream<bool> get entitlement => _entitlement.stream;

  @override
  Future<List<ProOffer>> offers() async => plans;

  @override
  Future<bool> buy(String offerId) async {
    bought.add(offerId);
    return buyOpens;
  }

  @override
  Future<bool?> restore() async {
    restores++;
    return owned;
  }

  @override
  void dispose() => _entitlement.close();
}

class FakeShareService implements ShareService {
  bool succeeds = true;
  final texts = <String>[];
  final images = <Uint8List?>[];

  @override
  Future<bool> share({required String text, Uint8List? png}) async {
    texts.add(text);
    images.add(png);
    return succeeds;
  }
}

class FakeFocusNotifications implements FocusNotifications {
  final shown = <DateTime>[];
  final texts = <FocusNotificationText>[];

  /// The sessions announced as complete, by their end time.
  final done = <DateTime>[];
  final doneTexts = <FocusNotificationText>[];
  int cancels = 0;

  @override
  Future<void> showRunning(DateTime endsAt, FocusNotificationText text) async {
    shown.add(endsAt);
    texts.add(text);
  }

  @override
  Future<void> showDone(DateTime endsAt, FocusNotificationText text) async {
    done.add(endsAt);
    doneTexts.add(text);
  }

  @override
  Future<void> cancel() async => cancels++;
}

class FakeHomeWidgetBridge implements HomeWidgetBridge {
  final snapshots = <WidgetSnapshot>[];
  bool pinSupported = true;
  int pinRequests = 0;

  @override
  bool get isSupported => true;

  @override
  Future<void> update(WidgetSnapshot snapshot) async => snapshots.add(snapshot);

  @override
  Future<bool> requestPin() async {
    pinRequests++;
    return pinSupported;
  }
}
