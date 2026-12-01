// Pruebas de Caché local y manejo de falta de conexión
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mantenimiento_universitario/data/auth_fake_repository.dart';
import 'package:mantenimiento_universitario/data/cliente_con_cache.dart';
import 'package:mantenimiento_universitario/data/sesion_controller.dart';
import 'package:mantenimiento_universitario/data/sesion_storage.dart';
import 'package:mantenimiento_universitario/data/incidencias_repository.dart';
import 'package:mantenimiento_universitario/models/estado_incidencia.dart';

final _url = Uri.parse('http://servidor/api/incidencias');

final _lista = [
  {
    'id_incidencia': 1,
    'titulo': 'Lámpara fundida en el pasillo',
    'estado': 'pendiente',
    'categoria': {'id_categoria': 1, 'nombre': 'Electricidad'},
    'reportado_por': {'id_usuario': 1, 'nombre': 'Ana López'},
    'operador': null,
    'fecha_creacion': '2026-11-11T15:30:00.000Z',
  },
];

http.Response _json(Object cuerpo, int codigo) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  codigo,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

// Servidor simulado al que se le puede "quitar la conexión"
class _Servidor {
  bool conectado = true;
  bool lento = false;
  int codigo = 200;

  MockClient get cliente => MockClient((peticion) async {
    if (!conectado) throw http.ClientException('Sin red', peticion.url);
    if (lento) await Future<void>.delayed(const Duration(milliseconds: 300));
    return _json(codigo == 200 ? _lista : {'ok': false}, codigo);
  });
}

ClienteConCache _cliente(_Servidor servidor, {int idUsuario = 1}) =>
    ClienteConCache(
      idUsuario: idUsuario,
      interno: servidor.cliente,
      tiempoMax: const Duration(milliseconds: 100),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    estadoConexion.value = const EstadoConexion.enLinea();
  });

  test('Con conexión responde normal y guarda la respuesta', () async {
    final servidor = _Servidor();
    final respuesta = await _cliente(servidor).get(_url);

    expect(respuesta.statusCode, 200);
    expect(respuesta.headers[ClienteConCache.encabezadoCache], isNull);
    expect(estadoConexion.value.sinConexion, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((k) => k.startsWith(ClienteConCache.prefijo)),
      hasLength(1),
    );
  });

  test('Sin conexión devuelve lo guardado y avisa con la fecha', () async {
    final servidor = _Servidor();
    final cliente = _cliente(servidor);
    await cliente.get(_url);

    servidor.conectado = false;
    final respuesta = await cliente.get(_url);

    expect(respuesta.statusCode, 200);
    expect(jsonDecode(utf8.decode(respuesta.bodyBytes)), _lista);
    expect(respuesta.headers[ClienteConCache.encabezadoCache], isNotNull);
    expect(estadoConexion.value.sinConexion, isTrue);
    expect(estadoConexion.value.datosDel, isNotNull);
  });

  test('Si el servidor no responde a tiempo también usa lo guardado', () async {
    final servidor = _Servidor();
    final cliente = _cliente(servidor);
    await cliente.get(_url);

    servidor.lento = true;
    final respuesta = await cliente.get(_url);

    expect(respuesta.statusCode, 200);
    expect(estadoConexion.value.sinConexion, isTrue);
  });

  test('Al recuperar la conexión vuelve a "en línea"', () async {
    final servidor = _Servidor();
    final cliente = _cliente(servidor);
    await cliente.get(_url);
    servidor.conectado = false;
    await cliente.get(_url);
    expect(estadoConexion.value.sinConexion, isTrue);

    servidor.conectado = true;
    await cliente.get(_url);

    expect(estadoConexion.value.sinConexion, isFalse);
  });

  test('Sin conexión y sin datos guardados deja pasar el error', () async {
    final servidor = _Servidor()..conectado = false;

    await expectLater(
      _cliente(servidor).get(_url),
      throwsA(isA<http.ClientException>()),
    );
    expect(estadoConexion.value.sinConexion, isTrue);
    expect(estadoConexion.value.datosDel, isNull);
  });

  test('Un error del servidor (500) no se guarda ni usa la caché', () async {
    final servidor = _Servidor();
    final cliente = _cliente(servidor);
    await cliente.get(_url);

    servidor.codigo = 500;
    final respuesta = await cliente.get(_url);

    expect(respuesta.statusCode, 500);
    expect(estadoConexion.value.sinConexion, isFalse);
  });

  test('Lo guardado es de cada usuario', () async {
    final servidor = _Servidor();
    await _cliente(servidor, idUsuario: 1).get(_url);

    servidor.conectado = false;
    await expectLater(
      _cliente(servidor, idUsuario: 2).get(_url),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('Cerrar sesión borra lo guardado', () async {
    final servidor = _Servidor();
    final cliente = _cliente(servidor);
    await cliente.get(_url);

    await ClienteConCache.borrarCache();

    servidor.conectado = false;
    await expectLater(cliente.get(_url), throwsA(isA<http.ClientException>()));
  });

  group('Datos de cada usuario', () {
    Future<int> guardados() async {
      final prefs = await SharedPreferences.getInstance();
      return prefs
          .getKeys()
          .where((k) => k.startsWith(ClienteConCache.prefijo))
          .length;
    }

    SesionController sesion() => SesionController(
      auth: FakeAuthRepository(demora: Duration.zero),
      storage: SesionStorage(),
    );

    test('Al cerrar sesión se borra lo guardado', () async {
      final controlador = sesion();
      await controlador.iniciarSesion('ana@correo.com', 'Ana12345');
      await _cliente(_Servidor(), idUsuario: 1).get(_url);
      expect(await guardados(), 1);

      await controlador.cerrarSesion();

      expect(await guardados(), 0);
    });

    test('Al entrar con otra cuenta no quedan datos de la anterior', () async {
      // Ana consultó datos y la sesión terminó sin cerrar (p. ej. expiró)
      await _cliente(_Servidor(), idUsuario: 1).get(_url);
      expect(await guardados(), 1);

      await sesion().iniciarSesion('luis@correo.com', 'Luis12345');

      expect(await guardados(), 0);
      // Y Luis, sin conexión, no recibe lo que consultó Ana
      await expectLater(
        _cliente(_Servidor()..conectado = false, idUsuario: 2).get(_url),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  group('Con el repositorio de incidencias', () {
    ApiIncidenciasRepository repositorio(_Servidor servidor) =>
        ApiIncidenciasRepository(
          baseUrl: 'http://servidor/api',
          token: 'abc',
          client: _cliente(servidor),
        );

    test('Sin conexión muestra la lista guardada', () async {
      final servidor = _Servidor();
      await repositorio(servidor).obtenerIncidencias();

      servidor.conectado = false;
      final lista = await repositorio(servidor).obtenerIncidencias();

      expect(lista.single.titulo, 'Lámpara fundida en el pasillo');
      expect(lista.single.estado, EstadoIncidencia.pendiente);
    });

    test('Mensajes claros sin conexión y con error del servidor', () async {
      final servidor = _Servidor()..conectado = false;
      await expectLater(
        repositorio(servidor).obtenerIncidencias(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensaje,
            'mensaje',
            mensajeSinConexion,
          ),
        ),
      );

      servidor
        ..conectado = true
        ..codigo = 503;
      await expectLater(
        repositorio(servidor).obtenerIncidencias(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensaje,
            'mensaje',
            'El servidor no está disponible en este momento. Intenta más tarde',
          ),
        ),
      );
    });

    test('Tiempo de espera sin datos guardados: mensaje claro', () async {
      // Servidor que nunca responde
      final repo = ApiIncidenciasRepository(
        baseUrl: 'http://servidor/api',
        token: 'abc',
        client: ClienteConCache(
          idUsuario: 1,
          interno: MockClient((_) => Completer<http.Response>().future),
          tiempoMax: const Duration(milliseconds: 50),
        ),
      );

      await expectLater(
        repo.obtenerIncidencias(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensaje,
            'mensaje',
            mensajeTiempoAgotado,
          ),
        ),
      );
    });
  });
}
