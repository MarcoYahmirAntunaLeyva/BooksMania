import 'package:digital_library/core/api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Default API base is configured', () {
    expect(Api.base, isNotEmpty);
  });

  test('New client starts unauthenticated', () {
    expect(Api().token, isNull);
  });
}