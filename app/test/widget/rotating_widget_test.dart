import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/rotating_widget.dart';

Widget _rotor({bool spinning = true, bool tickerEnabled = true}) {
  return FluentApp(
    home: TickerMode(
      enabled: tickerEnabled,
      child: RotatingWidget(
        duration: const Duration(seconds: 1),
        spinning: spinning,
        child: const SizedBox(width: 10, height: 10),
      ),
    ),
  );
}

Matrix4 _transform(WidgetTester tester, {bool skipOffstage = true}) {
  return tester
      .widget<Transform>(
        find.descendant(
          of: find.byType(RotatingWidget, skipOffstage: skipOffstage),
          matching: find.byType(Transform, skipOffstage: skipOffstage),
          skipOffstage: skipOffstage,
        ),
      )
      .transform;
}

double _angle(WidgetTester tester) {
  final m = _transform(tester);
  return math.atan2(m.entry(1, 0), m.entry(0, 0));
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  // Let the pending tick finish.
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('leaves no timer behind when not spinning', (tester) async {
    await tester.pumpWidget(_rotor(spinning: false));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    // No extra pump: fails if a timer is still pending.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('stops when spinning is turned off and starts again when turned on', (tester) async {
    await tester.pumpWidget(_rotor());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(_rotor(spinning: false));
    await tester.pump(const Duration(milliseconds: 100));
    final stopped = _transform(tester);

    await tester.pump(const Duration(seconds: 1));
    expect(_transform(tester), stopped);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(_rotor());
    await tester.pump(const Duration(milliseconds: 200));
    expect(_transform(tester), isNot(stopped));

    await _dispose(tester);
  });

  testWidgets('does not rotate while TickerMode is disabled', (tester) async {
    await tester.pumpWidget(_rotor(tickerEnabled: false));
    final start = _transform(tester);

    await tester.pump(const Duration(seconds: 1));
    expect(_transform(tester), start);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(_rotor());
    await tester.pump(const Duration(milliseconds: 200));
    expect(_transform(tester), isNot(start));

    await _dispose(tester);
  });

  testWidgets('pauses while the app is hidden and continues on resume', (tester) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(_rotor());
    await tester.pump(const Duration(milliseconds: 100));
    final before = _angle(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.binding.delayed(const Duration(milliseconds: 500)); // Hidden: no frames.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect((_angle(tester) - before).abs(), lessThan(0.3)); // At most one tick.
    final resumed = _transform(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_transform(tester), isNot(resumed));

    await _dispose(tester);
  });

  testWidgets('an already spinning widget stops when TickerMode is disabled', (tester) async {
    await tester.pumpWidget(_rotor());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_rotor(tickerEnabled: false));
    await tester.pump(const Duration(milliseconds: 100));
    final stopped = _transform(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_transform(tester), stopped);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await _dispose(tester);
  });

  testWidgets('an opaque page stops the covered rotor and popping it resumes rotation', (tester) async {
    await tester.pumpWidget(_rotor());
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(navigator.push(FluentPageRoute<void>(builder: (_) => const Text('Cover'))));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    final stopped = _transform(tester, skipOffstage: false);
    await tester.pump(const Duration(seconds: 1));
    expect(_transform(tester, skipOffstage: false), stopped);
    expect(tester.binding.hasScheduledFrame, isFalse);
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_transform(tester), isNot(stopped));
    await _dispose(tester);
  });

  testWidgets('disposing a hidden rotor does not restart its loop on resume', (tester) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(_rotor());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.binding.delayed(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
