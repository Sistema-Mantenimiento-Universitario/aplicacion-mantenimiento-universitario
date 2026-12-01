import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Persistencia local y manejo de falta de conexión

/// Si la app tiene conexión con el servidor. Lo escucha el aviso de
/// main.dart (widgets/aviso_conexion.dart)
class EstadoConexion {
  const EstadoConexion.enLinea() : sinConexion = false, datosDel = null;
  const EstadoConexion.sinConexion(this.datosDel) : sinConexion = true;

  final bool sinConexion;

  /// Cuándo se guardaron los datos que se muestran (null si no hay guardados)
  final DateTime? datosDel;

  @override
  bool operator ==(Object other) =>
      other is EstadoConexion &&
      other.sinConexion == sinConexion &&
      other.datosDel == datosDel;

  @override
  int get hashCode => Object.hash(sinConexion, datosDel);
}

final ValueNotifier<EstadoConexion> estadoConexion = ValueNotifier(
  const EstadoConexion.enLinea(),
);

/// Aumenta cuando el usuario toca "Reintentar" en el aviso; las pantallas
/// lo escuchan para volver a pedir sus datos al servidor
final ValueNotifier<int> solicitudRecarga = ValueNotifier(0);

void solicitarRecarga() => solicitudRecarga.value++;

/// Cliente HTTP con caché local.
///
/// - Cada GET que responde 200 se guarda en el dispositivo con
///   `shared_preferences` (Android, web y Windows).
/// - Si no hay conexión o el servidor no responde a tiempo, devuelve la
///   última respuesta guardada para esa URL y marca [estadoConexion] como
///   sin conexión.
/// - Si no hay nada guardado, deja pasar el error y el repositorio muestra
///   el mensaje correspondiente.
/// - POST, PUT, PATCH y DELETE no se guardan.
///
/// Lo guardado es de cada usuario y se borra al cerrar sesión.
class ClienteConCache extends http.BaseClient {
  ClienteConCache({
    required this.idUsuario,
    http.Client? interno,
    this.tiempoMax = const Duration(seconds: 8),
  }) : _interno = interno ?? http.Client();

  static const prefijo = 'cache_api_';

  /// Encabezado que se agrega a una respuesta que vino de la caché
  static const encabezadoCache = 'x-desde-cache';

  final int idUsuario;

  /// Espera máxima de un GET antes de usar lo guardado. Es menor que la
  /// del repositorio (15 s) para alcanzar a responder con la caché
  final Duration tiempoMax;
  final http.Client _interno;

  String _clave(Uri url) => '$prefijo${idUsuario}_$url';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method != 'GET') {
      try {
        final respuesta = await _interno.send(request);
        _marcarEnLinea();
        return respuesta;
      } on Exception {
        _marcarSinConexion(estadoConexion.value.datosDel);
        rethrow;
      }
    }

    try {
      final respuesta = await _interno
          .send(request)
          .then(http.Response.fromStream)
          .timeout(tiempoMax);
      // El servidor respondió (aunque sea con error): hay conexión
      _marcarEnLinea();
      if (respuesta.statusCode == 200) {
        await _guardar(request.url, respuesta.bodyBytes);
      }
      return _aStream(request, respuesta.statusCode, respuesta.bodyBytes, {
        ...respuesta.headers,
      });
    } on Exception {
      // Sin conexión o tiempo de espera agotado
      final guardada = await _leer(request.url);
      if (guardada == null) {
        _marcarSinConexion(estadoConexion.value.datosDel);
        rethrow;
      }
      _marcarSinConexion(guardada.fecha);
      return _aStream(request, 200, guardada.cuerpo, {
        'content-type': 'application/json; charset=utf-8',
        encabezadoCache: guardada.fecha.toIso8601String(),
      });
    }
  }

  @override
  void close() => _interno.close();

  Future<void> _guardar(Uri url, List<int> cuerpo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _clave(url),
        jsonEncode({
          'fecha': DateTime.now().toIso8601String(),
          'cuerpo': utf8.decode(cuerpo, allowMalformed: true),
        }),
      );
    } catch (_) {
      // Si no se puede guardar (p. ej. almacenamiento lleno) la app sigue
    }
  }

  Future<({DateTime fecha, List<int> cuerpo})?> _leer(Uri url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texto = prefs.getString(_clave(url));
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        fecha: DateTime.parse(json['fecha'] as String),
        cuerpo: utf8.encode(json['cuerpo'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  static http.StreamedResponse _aStream(
    http.BaseRequest request,
    int codigo,
    List<int> cuerpo,
    Map<String, String> encabezados,
  ) => http.StreamedResponse(
    Stream.value(cuerpo),
    codigo,
    contentLength: cuerpo.length,
    headers: encabezados,
    request: request,
  );

  static void _marcarEnLinea() {
    if (estadoConexion.value.sinConexion) {
      estadoConexion.value = const EstadoConexion.enLinea();
    }
  }

  static void _marcarSinConexion(DateTime? datosDel) {
    estadoConexion.value = EstadoConexion.sinConexion(datosDel);
  }

  /// Borra todo lo guardado (se llama al cerrar sesión)
  static Future<void> borrarCache() async {
    final prefs = await SharedPreferences.getInstance();
    for (final clave in prefs.getKeys().toList()) {
      if (clave.startsWith(prefijo)) await prefs.remove(clave);
    }
    _marcarEnLinea();
  }
}
