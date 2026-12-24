import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/presentation/widgets/bits.dart';

void main() {
  Widget app(Widget child) => MaterialApp(home: Center(child: child));
  Finder paint() => find.descendant(
      of: find.byType(Bits), matching: find.byType(CustomPaint));

  testWidgets('keeps its size, and shrinks in a narrow place', (tester) async {
    await tester.pumpWidget(app(const Bits(value: 0.4, size: 10)));
    expect(tester.getSize(paint()), const Size(127, 10));

    await tester.pumpWidget(
        app(const SizedBox(width: 60, child: Bits(value: 0.4, size: 10))));
    expect(tester.getSize(paint()).width, 60);
  });

  testWidgets('tells screen readers the progress', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(const Bits(value: 0.42)));
    expect(tester.getSemantics(find.byType(Bits)),
        matchesSemantics(label: 'Progress', value: '42%'));
    await tester.pumpWidget(app(const Bits(value: double.nan)));
    expect(tester.getSemantics(find.byType(Bits)),
        matchesSemantics(label: 'Progress', value: '0%'));
    semantics.dispose();
  });
}
