// Pruebas de las pantallas que corresponden solo al usuario:
// el operador no las puede abrir aunque escriba la dirección
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mantenimiento_universitario/data/auth_fake_repository.dart';
import 'package:mantenimiento_universitario/data/incidencias_fake_repository.dart';
import 'package:mantenimiento_universitario/data/incidencias_repository.dart';
import 'package:mantenimiento_universitario/data/sesion_storage.dart';
import 'package:mantenimiento_universitario/main.dart';
import 'package:mantenimiento_universitario/models/datos_incidencia.dart';
import 'package:mantenimiento_universitario/pages/listado_incidencias_page.dart';
import 'package:mantenimiento_universitario/pages/panel_operador_page.dart';
import 'package:mantenimiento_universitario/pages/rutas.dart';

const _avisoOperador = 'Solo los usuarios pueden reportar y editar incidencias';

const _ana = {
  'id_usuario': 1,
  'nombre': 'Ana López',
  'correo': 'ana@correo.com',
  'rol': 'usuario',
};

const _luis = {
  'id_usuario': 2,
  'nombre': 'Luis Pérez',
  'correo': 'luis@correo.com',
  'rol': 'operador',
};

// Abre la app con la sesión de esa persona directamente en una ruta,
// como si escribiera la dirección en el navegador
Future<void> _abrirComo(
  WidgetTester tester,
  Map<String, Object> persona,
  String ruta,
) async {
  SharedPreferences.setMockInitialValues({
    SesionStorage.claveToken: 'fake-token-${persona['id_usuario']}',
    SesionStorage.claveUsuario: jsonEncode(persona),
  });

  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.binding.platformDispatcher.defaultRouteNameTestValue = ruta;
  addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);

  await tester.pumpWidget(
    MyApp(
      authRepository: FakeAuthRepository(demora: Duration.zero),
      sesionStorage: SesionStorage(),
      crearIncidenciasRepository: (u) => FakeIncidenciasRepository(
        idUsuario: u.id,
        esOperador: u.esOperador,
        demora: Duration.zero,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Operador', () {
    testWidgets('No puede abrir el formulario para crear', (tester) async {
      await _abrirComo(tester, _luis, Rutas.nuevaIncidencia);

      expect(find.text(_avisoOperador), findsOneWidget);
      expect(find.text('Crear incidencia'), findsNothing);
    });

    testWidgets('No puede abrir el formulario para editar', (tester) async {
      await _abrirComo(tester, _luis, Rutas.editar(1));

      expect(find.text(_avisoOperador), findsOneWidget);
      expect(find.text('Guardar cambios'), findsNothing);
    });

    testWidgets('En el listado del usuario ve su panel', (tester) async {
      await _abrirComo(tester, _luis, Rutas.misIncidencias);

      expect(find.byType(PanelOperadorPage), findsOneWidget);
      expect(find.byType(ListadoIncidenciasPage), findsNothing);
    });

    test('El repositorio rechaza la creación con 403', () async {
      final repositorio = FakeIncidenciasRepository(
        idUsuario: 2,
        esOperador: true,
        demora: Duration.zero,
      );

      await expectLater(
        repositorio.crearIncidencia(
          const DatosIncidencia(
            titulo: 'Silla rota en el aula 5',
            descripcion: 'Una silla de la primera fila está rota.',
            idCategoria: 3,
            ubicacionTexto: 'Edificio 5, aula 5',
          ),
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
    });
  });

  group('Usuario', () {
    testWidgets('Puede abrir el formulario para crear', (tester) async {
      await _abrirComo(tester, _ana, Rutas.nuevaIncidencia);

      expect(find.text('Crear incidencia'), findsOneWidget);
      expect(find.text(_avisoOperador), findsNothing);
    });

    testWidgets('Puede abrir el formulario para editar', (tester) async {
      await _abrirComo(tester, _ana, Rutas.editar(1));

      expect(find.text('Guardar cambios'), findsOneWidget);
      expect(find.text(_avisoOperador), findsNothing);
    });

    testWidgets('Ve su listado y no el panel', (tester) async {
      await _abrirComo(tester, _ana, Rutas.misIncidencias);

      expect(find.byType(ListadoIncidenciasPage), findsOneWidget);
      expect(find.byType(PanelOperadorPage), findsNothing);
    });
  });
}
