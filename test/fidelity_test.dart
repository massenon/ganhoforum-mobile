import 'dart:ui' show CheckedState;
import 'package:flutter_test/flutter_test.dart';
import 'package:ganho_forum/app/theme.dart';
import 'package:ganho_forum/core/ui/widgets.dart';
import 'package:ganho_forum/features/auth/login_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show host;

void main() {
  testWidgets('connexion à 160 % de taille de texte : aucun débordement', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.6)),
      child: host(const LoginScreen()),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('connexion : les champs ont un nom accessible', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(host(const LoginScreen()));
    expect(find.bySemanticsLabel(RegExp('Adresse e-mail ou nom d’utilisateur')), findsWidgets);
    h.dispose();
  });

  testWidgets('GnTag n’est pas interactive (pas une case à cocher)', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(host(const GnTag('2 min de lecture')));
    final n = tester.getSemantics(find.text('2 min de lecture'));
    expect(n.flagsCollection.isChecked, CheckedState.none);
    expect(n.flagsCollection.isButton, isFalse);
    h.dispose();
  });

  testWidgets('puce sélectionnée : texte lisible (contraste AA) en clair et en nuit', (tester) async {
    for (final b in [Brightness.light, Brightness.dark]) {
      final t = buildTheme(b);
      final style = t.chipTheme.labelStyle!;
      final sel = WidgetStateProperty.resolveAs(style, <WidgetState>{WidgetState.selected});
      final bg = t.chipTheme.selectedColor!;
      expect(_ratio(sel.color!, bg), greaterThanOrEqualTo(4.5), reason: '$b');
    }
  });
}

double _lum(Color c) {
  double f(double v) => v <= 0.03928 ? v / 12.92 : _pow((v + 0.055) / 1.055);
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _pow(double x) => x <= 0 ? 0 : _exp(2.4 * _ln(x));
double _ln(double x) => x <= 0 ? 0 : (x == 1 ? 0 : _lnImpl(x));
double _lnImpl(double x) {
  // série de Mercator sur ((x-1)/(x+1))
  final y = (x - 1) / (x + 1);
  var s = 0.0, p = y;
  for (var i = 1; i < 60; i += 2) {
    s += p / i;
    p *= y * y;
  }
  return 2 * s;
}

double _exp(double x) {
  var s = 1.0, t = 1.0;
  for (var i = 1; i < 40; i++) {
    t *= x / i;
    s += t;
  }
  return s;
}

double _ratio(Color a, Color b) {
  final l1 = _lum(a), l2 = _lum(b);
  final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}
