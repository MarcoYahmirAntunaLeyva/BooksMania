import 'package:digital_library/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Digital Library login screen renders', (tester) async {
    await tester.pumpWidget(const LibraryApp());

    expect(find.text('Digital Library'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Crear cuenta de estudiante'), findsOneWidget);
  });
}