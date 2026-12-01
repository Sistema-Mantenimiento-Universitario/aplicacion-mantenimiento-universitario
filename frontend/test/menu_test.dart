// Pruebas del menú: Opciones de cada rol y cambio de pantalla
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mantenimiento_universitario/data/auth_fake_repository.dart';
import 'package:mantenimiento_universitario/data/incidencias_fake_repository.dart';
import 'package:mantenimiento_universitario/data/sesion_storage.dart';
import 'package:mantenimiento_universitario/main.dart';
import 'package:mantenimiento_universitario/pages/formulario_incidencia_page.dart';
import 'package:mantenimiento_universitario/pages/home_page.dart';
import 'package:mantenimiento_universitario/pages/listado_incidencias_page.dart';
import 'package:mantenimiento_universitario/pages/panel_operador_page.dart';
import 'package:mantenimiento_universitario/pages/perfil_page.dart';
import 'package:mantenimiento_universitario/pages/rutas.dart';
import 'package:mantenimiento_universitario/widgets/menu_inferior.dart';
import 'package:mantenimiento_universitario/widgets/menu_lateral.dart';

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

// Abre la app en una ventana de ese ancho. Sin persona, no hay sesión
Future<void> _abrir(
  WidgetTester tester, {
  Map<String, Object>? persona,
  double ancho = 1300,
  String ruta = Rutas.inicio,
}) async {
  SharedPreferences.setMockInitialValues({
    if (persona != null)
      SesionStorage.claveToken: 'fake-token-${persona['id_usuario']}',
    if (persona != null) SesionStorage.claveUsuario: jsonEncode(persona),
  });

  tester.view.physicalSize = Size(ancho, 1600);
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

Finder _enMenu(String texto) =>
    find.descendant(of: find.byType(MenuLateral), matching: find.text(texto));

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.tap(_enMenu(texto));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El usuario ve sus opciones', (tester) async {
    await _abrir(tester, persona: _ana);

    expect(_enMenu('Inicio'), findsOneWidget);
    expect(_enMenu('Nueva incidencia'), findsOneWidget);
    expect(_enMenu('Mis incidencias'), findsOneWidget);
    expect(_enMenu('Perfil'), findsOneWidget);
    expect(_enMenu('Administrar'), findsNothing);
  });

  testWidgets('El operador ve sus opciones', (tester) async {
    await _abrir(tester, persona: _luis);

    expect(_enMenu('Administrar'), findsOneWidget);
    expect(_enMenu('Nueva incidencia'), findsNothing);
    expect(_enMenu('Mis incidencias'), findsNothing);
  });

  testWidgets('Cambia de pantalla y regresa al inicio', (tester) async {
    await _abrir(tester, persona: _ana);

    await _tocar(tester, 'Mis incidencias');
    expect(find.byType(ListadoIncidenciasPage), findsOneWidget);

    await _tocar(tester, 'Nueva incidencia');
    expect(find.byType(FormularioIncidenciaPage), findsOneWidget);

    await _tocar(tester, 'Perfil');
    expect(find.byType(PerfilPage), findsOneWidget);

    await _tocar(tester, 'Inicio');
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(PerfilPage), findsNothing);
  });

  testWidgets('No acumula pantallas: un regreso lleva al inicio', (
    tester,
  ) async {
    await _abrir(tester, persona: _ana);

    await _tocar(tester, 'Mis incidencias');
    await _tocar(tester, 'Nueva incidencia');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(ListadoIncidenciasPage), findsNothing);
  });

  testWidgets('El operador abre su panel', (tester) async {
    await _abrir(tester, persona: _luis);

    await _tocar(tester, 'Administrar');

    expect(find.byType(PanelOperadorPage), findsOneWidget);
  });

  testWidgets('El detalle no lleva menú y al regresar vuelve a salir', (
    tester,
  ) async {
    await _abrir(tester, persona: _ana);
    await _tocar(tester, 'Mis incidencias');

    await tester.tap(find.text('Lámpara fundida en el pasillo').last);
    await tester.pumpAndSettle();
    expect(find.byType(MenuLateral), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MenuLateral), findsOneWidget);
  });

  testWidgets('Sin sesión no hay menú', (tester) async {
    await _abrir(tester);

    expect(find.byType(MenuLateral), findsNothing);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('Cierra la sesión solo si se confirma', (tester) async {
    await _abrir(tester, persona: _ana);

    await _tocar(tester, 'Cerrar sesión');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    await _tocar(tester, 'Cerrar sesión');
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.byType(MenuLateral), findsNothing);
  });

  testWidgets('En una pantalla angosta no sale el menú lateral', (
    tester,
  ) async {
    await _abrir(tester, persona: _ana, ancho: 420);

    expect(find.byType(MenuLateral), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  group('Menú inferior', () {
    Finder enBarra(String texto) => find.descendant(
      of: find.byType(MenuInferior),
      matching: find.text(texto),
    );

    Future<void> tocar(WidgetTester tester, String texto) async {
      await tester.tap(enBarra(texto));
      await tester.pumpAndSettle();
    }

    testWidgets('Cada rol ve sus opciones', (tester) async {
      await _abrir(tester, persona: _ana, ancho: 420);

      expect(enBarra('Inicio'), findsOneWidget);
      expect(enBarra('Nueva'), findsOneWidget);
      expect(enBarra('Mis incidencias'), findsOneWidget);
      expect(enBarra('Perfil'), findsOneWidget);
      expect(enBarra('Administrar'), findsNothing);
    });

    testWidgets('El operador solo ve las suyas', (tester) async {
      await _abrir(tester, persona: _luis, ancho: 420);

      expect(enBarra('Administrar'), findsOneWidget);
      expect(enBarra('Nueva'), findsNothing);
      expect(enBarra('Mis incidencias'), findsNothing);
    });

    testWidgets('Cambia de pantalla y regresa al inicio', (tester) async {
      await _abrir(tester, persona: _ana, ancho: 420);

      await tocar(tester, 'Mis incidencias');
      expect(find.byType(ListadoIncidenciasPage), findsOneWidget);

      await tocar(tester, 'Nueva');
      expect(find.byType(FormularioIncidenciaPage), findsOneWidget);

      await tocar(tester, 'Inicio');
      expect(find.byType(FormularioIncidenciaPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('Se oculta con el teclado abierto', (tester) async {
      await _abrir(
        tester,
        persona: _ana,
        ancho: 420,
        ruta: Rutas.nuevaIncidencia,
      );
      expect(find.byType(MenuInferior), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      await tester.pumpAndSettle();
      expect(find.byType(MenuInferior), findsNothing);
    });

    testWidgets('Sin sesión no sale', (tester) async {
      await _abrir(tester, ancho: 420);

      expect(find.byType(MenuInferior), findsNothing);
    });
  });
}
