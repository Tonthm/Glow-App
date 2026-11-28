import 'package:flutter_test/flutter_test.dart';
import 'package:glow/theme/app_theme.dart';
import 'package:glow/theme/widgets/glow_fold.dart';
import 'package:glow/theme/widgets/glow_mascot.dart';
import 'package:glow/theme/widgets/glow_motion.dart';
import 'package:glow/theme/widgets/glow_primary_button.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
  theme: GlowAppTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('mascot changes pose without changing its space', (tester) async {
    await tester.pumpWidget(_app(const GlowMascot(pose: GlowMascotPose.ready)));
    final before = tester.getRect(find.byType(GlowMascot));
    await tester.pumpWidget(
      _app(const GlowMascot(pose: GlowMascotPose.sleeping)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(Image), findsNWidgets(2));
    expect(tester.getRect(find.byType(GlowMascot)), before);
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(
      (tester.widget<Image>(find.byType(Image)).image as AssetImage).assetName,
      'assets/mascots/sleeping.png',
    );
  });

  testWidgets('outgoing content cannot receive a second action', (
    tester,
  ) async {
    var taps = 0;
    Widget content(String label) => _app(
      GlowSwap(
        child: TextButton(
          key: ValueKey(label),
          onPressed: () => taps++,
          child: Text(label),
        ),
      ),
    );
    await tester.pumpWidget(content('ก่อน'));
    await tester.pumpWidget(content('หลัง'));
    await tester.pump(const Duration(milliseconds: 80));
    final outgoing = find.ancestor(
      of: find.text('ก่อน'),
      matching: find.byType(IgnorePointer),
    );
    expect(
      tester
          .widgetList<IgnorePointer>(outgoing)
          .any((widget) => widget.ignoring),
      isTrue,
    );
    await tester.tap(find.text('หลัง'));
    expect(taps, 1);
  });

  testWidgets('reduce motion changes artwork and folds immediately', (
    tester,
  ) async {
    Widget content(GlowMascotPose pose) => _app(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlowMascot(pose: pose),
          const GlowFold(
            icon: Icons.bedtime,
            title: 'แผน',
            child: Text('รายละเอียด'),
          ),
        ],
      ),
      reduced: true,
    );
    await tester.pumpWidget(content(GlowMascotPose.ready));
    await tester.pumpWidget(content(GlowMascotPose.sleeping));
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(
      tester
          .widget<ExpansionTile>(find.byType(ExpansionTile))
          .expansionAnimationStyle!
          .duration,
      Duration.zero,
    );
    await tester.tap(find.text('แผน'));
    await tester.pump();
    expect(find.text('รายละเอียด').hitTestable(), findsOneWidget);
  });

  testWidgets('primary press runs once and can be disposed during motion', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(GlowPrimaryButton(label: 'ทำ', onPressed: () => taps++)),
    );
    await tester.tap(find.text('ทำ'));
    await tester.tap(find.text('ทำ'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    await tester.tap(find.text('ทำ'));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(taps, 1);
  });

  testWidgets('reduced motion and browser share actions do not wait', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        GlowPrimaryButton(label: 'ทำ', onPressed: () => taps++),
        reduced: true,
      ),
    );
    await tester.tap(find.text('ทำ'));
    expect(taps, 1);
    await tester.pumpWidget(
      _app(
        GlowPrimaryButton(
          label: 'แชร์',
          immediate: true,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('แชร์'));
    expect(taps, 2);
    await tester.pumpAndSettle();
    expect(taps, 2);
  });
}
