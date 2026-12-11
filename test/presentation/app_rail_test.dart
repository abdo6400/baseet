import 'dart:ui' show PointerDeviceKind;

import 'package:baseet/core/common/widgets/layout/app_rail.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// الشريط الجانبي بيتعامل زي أي برنامج ويندوز: هوفر، وتركيز واضح،
/// وأسهم وEnter. التستات دي بتقيس الحالات مش الشكل.
void main() {
  Future<void> pumpRail(
    WidgetTester tester, {
    required void Function() onHome,
    required void Function() onReports,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              AppRail(
                sections: [
                  AppRailSection(
                    title: 'الشغل اليومي',
                    entries: [
                      AppRailEntry(
                        label: 'الرئيسية',
                        icon: Icons.home_outlined,
                        selected: true,
                        onTap: onHome,
                      ),
                      AppRailEntry(
                        label: 'التقارير',
                        icon: Icons.bar_chart_outlined,
                        onTap: onReports,
                      ),
                    ],
                  ),
                ],
                footer: [
                  AppRailEntry(
                    label: 'الإعدادات',
                    icon: Icons.settings_outlined,
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  BoxDecoration decorationOf(WidgetTester tester, String label) {
    final containers = tester
        .widgetList<Container>(
          find.ancestor(of: find.text(label), matching: find.byType(Container)),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .toList();
    return containers.firstWhere((d) => d.color != null);
  }

  testWidgets('hover fills the row without changing the label colour',
      (tester) async {
    await pumpRail(tester, onHome: () {}, onReports: () {});
    final scheme = Theme.of(tester.element(find.byType(AppRail))).colorScheme;

    expect(decorationOf(tester, 'التقارير').color, Colors.transparent);
    final before = tester.widget<Text>(find.text('التقارير')).style?.color;
    expect(before, isNotNull);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('التقارير')));
    await tester.pumpAndSettle();

    expect(decorationOf(tester, 'التقارير').color, isNot(Colors.transparent));
    expect(
      tester.widget<Text>(find.text('التقارير')).style?.color,
      before,
    );
    expect(scheme.primary, isNotNull);
  });

  testWidgets(
      'Tab reaches the rail, arrows move, Enter opens, focus ring shows',
      (tester) async {
    var home = 0;
    var reports = 0;
    await pumpRail(tester, onHome: () => home++, onReports: () => reports++);
    final scheme = Theme.of(tester.element(find.byType(AppRail))).colorScheme;

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();

    // أول صف هو اللي واخد التركيز، وحلقة التركيز بلون الفلوس.
    expect(decorationOf(tester, 'الرئيسية').border, isNotNull);
    expect(
      (decorationOf(tester, 'الرئيسية').border! as Border).top.color,
      scheme.tertiary,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(
      (decorationOf(tester, 'التقارير').border! as Border).top.color,
      scheme.tertiary,
    );
    expect(decorationOf(tester, 'الرئيسية').border, isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(reports, 1);
    expect(home, 0);
  });
}
