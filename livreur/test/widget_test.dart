import 'package:flutter_test/flutter_test.dart';

import 'package:livreur/main.dart';

void main() {
  testWidgets('Affiche l’écran de configuration', (WidgetTester tester) async {
    await tester.pumpWidget(const LivreurApp(configured: false));
    expect(find.text('Configuration requise'), findsOneWidget);
  });
}
