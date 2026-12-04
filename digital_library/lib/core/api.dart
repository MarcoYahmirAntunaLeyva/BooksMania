import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Error con un mensaje listo para mostrarse al usuario.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class Api {
  /// URL base de la API.
  /// - Si se pasa --dart-define=API_URL=..., se usa esa.
  /// - En el emulador de Android, localhost es el propio emulador, por eso se usa 10.0.2.2.
  /// - En Web / escritorio se usa localhost.
  static String get base {
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3333/api';
    }
    return 'http://localhost:3333/api';
  }

  String? token;

  static const Map<String, String> _translations = {
    'Invalid user credentials': 'Correo o contraseña incorrectos.',
    'Unauthorized access': 'Tu sesión expiró. Inicia sesión de nuevo.',
    'Email already registered': 'Ese correo ya está registrado.',
    'Administrator required': 'Esta acción es solo para administradores.',
    'Student required': 'Los administradores no pueden solicitar préstamos.',
    'Active request already exists': 'Ya tienes una solicitud activa para este libro.',
    'No copies available': 'No hay copias disponibles de este libro.',
    'Invalid loan transition': 'Esa acción ya no es válida para este préstamo.',
    'Copies below active loans': 'Las copias no pueden ser menos que los préstamos activos.',
    'Book already imported': 'Ese libro ya está en el catálogo.',
    'Book request already exists': 'Ya existe una solicitud pendiente para este libro.',
    'Book request not found': 'Solicitud de libro no encontrada.',
    'Book not found': 'Libro no encontrado.',
    'Loan not found': 'Préstamo no encontrado.',
    'External book not found': 'No se encontró el libro en Open Library.',
    'External API busy': 'Open Library está ocupado. Intenta de nuevo en unos segundos.',
    'User not found': 'Usuario no encontrado.',
    'User has active loans': 'Este usuario tiene préstamos aprobados sin devolver. Registra la devolución primero.',
    'Current password required': 'Escribe tu contraseña actual para cambiar el correo o la contraseña.',
    'Current password is incorrect': 'La contraseña actual es incorrecta.',
    'You cannot remove your own administrator role': 'No puedes quitarte tu propio rol de administrador.',
    'You cannot delete your own account here': 'No puedes eliminar tu propia cuenta desde aquí. Usa Mi perfil.',
    'Administrators cannot delete their own account': 'Los administradores no pueden eliminar su propia cuenta.',
    'Book provider unavailable': 'Open Library no responde ahora. Intenta de nuevo en unos segundos.',
  };

  static String _messageFrom(dynamic data, int status) {
    String text = '';
    if (data is Map) {
      final direct = data['message'];
      final errors = data['errors'];
      if (direct is String && direct.isNotEmpty) {
        text = direct;
      } else if (errors is List && errors.isNotEmpty) {
        text = errors
            .map((e) => e is Map ? (e['message']?.toString() ?? '') : e.toString())
            .where((m) => m.isNotEmpty)
            .join('\n');
      }
    }
    if (text.isEmpty) text = 'Error del servidor ($status).';
    return _translations[text] ?? text;
  }

  Future<dynamic> call(String method, String path, [Map<String, dynamic>? body]) async {
    final request = http.Request(method, Uri.parse('$base$path'));
    request.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (body != null) request.body = jsonEncode(body);

    http.Response res;
    try {
      res = await http.Response.fromStream(await request.send())
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const ApiException('El servidor tardó demasiado en responder.');
    } catch (_) {
      throw ApiException(
        'No se pudo conectar con la API ($base). Verifica que esté encendida (node ace serve).',
      );
    }

    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        data = null;
      }
    }
    if (res.statusCode >= 400) {
      throw ApiException(_messageFrom(data, res.statusCode));
    }
    return data;
  }
}