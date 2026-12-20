import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/main_preview.dart';

import 'support/shots.dart';

/// Reports the size its surroundings claim the screen has.
class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: Text('${size.width.round()} x ${size.height.round()}')),
      ),
    );
  }
}

void main() {
  Future<void> pumpAt(WidgetTester tester, Size window) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = window;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: shotBoundaryKey,
        child: const PreviewFrame(child: _Probe()),
      ),
    );
  }

  testWidgets('a phone-sized window is left alone', (tester) async {
    await pumpAt(tester, const Size(390, 800));
    expect(find.text('390 x 800'), findsOneWidget);
    expect(tester.getSize(find.byType(Scaffold)), const Size(390, 800));
  });

  testWidgets('a wide window shows the app as a phone', (tester) async {
    await pumpAt(tester, const Size(1280, 1000));
    expect(find.text('412 x 892'), findsOneWidget);
    expect(tester.getSize(find.byType(Scaffold)), const Size(412, 892));
    expect(find.text('Pagdandi'), findsOneWidget);
  });

  testWidgets('a short wide window shrinks the phone to fit', (tester) async {
    await pumpAt(tester, const Size(900, 600));
    final size = tester.getSize(find.byType(Scaffold));
    expect(size.width, 412);
    expect(size.height, lessThan(600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a window just above the breakpoint has no caption', (tester) async {
    await pumpAt(tester, const Size(600, 900));
    expect(find.text('Pagdandi'), findsNothing);
    expect(tester.getSize(find.byType(Scaffold)).width, 412);
  });
}
