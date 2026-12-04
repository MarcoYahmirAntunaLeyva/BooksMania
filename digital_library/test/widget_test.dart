import 'package:digital_library/core/api.dart';
import 'package:digital_library/features/library_page.dart';
import 'package:digital_library/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeApi extends Api {
  final String role;
  final List<Map<String, dynamic>> calls = [];

  _FakeApi(this.role);

  @override
  Future<dynamic> call(String method, String path, [Map<String, dynamic>? body]) async {
    calls.add({'method': method, 'path': path, 'body': body});
    if (path == '/auth/login') return {'token': 'fake-token'};
    if (path == '/users/me') {
      return {'id': 1, 'full_name': 'Test User', 'email': 'u@test.com', 'role': role};
    }
    if (path == '/books') return [];
    if (path == '/book-requests/me') {
      return [
        {
          'id': 10,
          'title': 'Clean Architecture',
          'author': 'Robert C. Martin',
          'status': 'pending',
          'external_key': null,
        },
      ];
    }
    if (path == '/book-requests') {
      return [
        {
          'id': 10,
          'title': 'Clean Architecture',
          'author': 'Robert C. Martin',
          'status': 'pending',
          'external_key': null,
          'user_name': 'Demo Student',
        },
      ];
    }
    return {'status': 'ok'};
  }
}

Future<void> _signIn(WidgetTester tester, _FakeApi api) async {
  await tester.pumpWidget(MaterialApp(home: LibraryPage(api: api)));
  await tester.enterText(find.byType(TextField).at(0), 'u@test.com');
  await tester.enterText(find.byType(TextField).at(1), 'Secret123!');
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('BooksMania login screen renders', (tester) async {
    await tester.pumpWidget(const LibraryApp());

    expect(find.text('BooksMania'), findsOneWidget);
    expect(find.text('Bienvenido a BooksMania'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Crear cuenta de estudiante'), findsOneWidget);
  });

  testWidgets('Student can submit a manual book registration request', (tester) async {
    final api = _FakeApi('student');
    await _signIn(tester, api);

    expect(find.text('Solicitar libro'), findsOneWidget);
    expect(find.text('Mis solicitudes'), findsOneWidget);

    await tester.tap(find.text('Solicitar libro'));
    await tester.pumpAndSettle();

    expect(find.text('Solicitar registro de libro'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Título'), 'Clean Architecture');
    await tester.enterText(find.widgetWithText(TextField, 'Autor'), 'Robert C. Martin');
    await tester.tap(find.text('Enviar solicitud'));
    await tester.pumpAndSettle();

    expect(
      api.calls.any(
        (c) =>
            c['method'] == 'POST' &&
            c['path'] == '/book-requests' &&
            (c['body'] as Map)['title'] == 'Clean Architecture',
      ),
      isTrue,
    );
    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.text('Estado: Pendiente'), findsOneWidget);
  });

  testWidgets('Admin can approve a book request specifying copies', (tester) async {
    final api = _FakeApi('admin');
    await _signIn(tester, api);

    expect(find.text('Préstamos'), findsOneWidget);
    expect(find.text('Altas de libros'), findsOneWidget);

    await tester.tap(find.text('Altas de libros'));
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.text('Solicitado por: Demo Student'), findsOneWidget);

    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();

    expect(find.text('Aprobar registro de libro'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Cantidad de copias'), '5');
    await tester.tap(find.text('Aprobar y añadir'));
    await tester.pumpAndSettle();

    expect(
      api.calls.any(
        (c) =>
            c['method'] == 'PATCH' &&
            c['path'] == '/book-requests/10/approve' &&
            (c['body'] as Map)['copies'] == 5,
      ),
      isTrue,
    );
  });
}
