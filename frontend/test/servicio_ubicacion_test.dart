// Si el plugin de ubicación falla el servicio da un mensaje claro
import 'package:flutter_test/flutter_test.dart';

import 'package:mantenimiento_universitario/services/servicio_ubicacion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // En las pruebas no existe el plugin del GPS, así que falla al consultarlo
  test('Un error inesperado del GPS se convierte en un mensaje', () async {
    await expectLater(
      const ServicioUbicacion().obtenerUbicacion(),
      throwsA(
        isA<UbicacionException>().having(
          (e) => e.mensaje,
          'mensaje',
          'No se pudo obtener la ubicación',
        ),
      ),
    );
  });
}
