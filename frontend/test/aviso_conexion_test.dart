// Pruebas del aviso de "Sin conexión"
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mantenimiento_universitario/data/cliente_con_cache.dart';
import 'package:mantenimiento_universitario/theme/app_theme.dart';
import 'package:mantenimiento_universitario/widgets/aviso_conexion.dart';

Future<void> _abrir(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      builder: (context, pantalla) => AvisoConexion(child: pantalla!),
      home: const Scaffold(body: Text('Pantalla principal')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => estadoConexion.value = const EstadoConexion.enLinea());

  testWidgets('Con conexión no se muestra el aviso', (tester) async {
    await _abrir(tester);

    expect(find.text('Pantalla principal'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsNothing);
  });

  testWidgets('Sin conexión muestra el aviso con la fecha de los datos', (
    tester,
  ) async {
    await _abrir(tester);

    estadoConexion.value = EstadoConexion.sinConexion(
      DateTime(2026, 11, 24, 18, 40),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Sin conexión   Mostrando datos guardados el 24/11 a las 18:40',
      ),
      findsOneWidget,
    );
    // La pantalla sigue visible debajo del aviso
    expect(find.text('Pantalla principal'), findsOneWidget);
  });

  testWidgets('Reintentar pide recargar y el aviso se quita al reconectar', (
    tester,
  ) async {
    await _abrir(tester);
    estadoConexion.value = const EstadoConexion.sinConexion(null);
    await tester.pumpAndSettle();
    expect(find.text('Sin conexión con el servidor'), findsOneWidget);

    final antes = solicitudRecarga.value;
    await tester.tap(find.text('Reintentar'));
    expect(solicitudRecarga.value, antes + 1);

    estadoConexion.value = const EstadoConexion.enLinea();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.wifi_off), findsNothing);
  });

  testWidgets('El aviso no reinicia la navegación', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        builder: (context, pantalla) => AvisoConexion(child: pantalla!),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const Scaffold(body: Text('Segunda pantalla')),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    estadoConexion.value = const EstadoConexion.sinConexion(null);
    await tester.pumpAndSettle();

    expect(find.text('Segunda pantalla'), findsOneWidget);
  });
}
