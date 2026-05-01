// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:homewarden_app/main.dart';

void main() {
  testWidgets('App opens and navigates to login', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Домашний помощник'), findsOneWidget);

    await tester.tap(find.text('ВХОД'));
    await tester.pumpAndSettle();

    expect(find.text('Вход в систему'), findsOneWidget);
  });
}
