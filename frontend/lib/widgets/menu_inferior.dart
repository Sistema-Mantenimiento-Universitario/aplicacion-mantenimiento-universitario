import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'menu_principal.dart';

// Menú del celular
class MenuInferior extends StatelessWidget {
  const MenuInferior({
    super.key,
    required this.opciones,
    required this.rutaActual,
    required this.onIr,
  });

  final List<OpcionMenu> opciones;
  final String? rutaActual;
  final ValueChanged<String> onIr;

  static const _alto = 72.0;

  // Espacio a los lados, para que la curva no choque con las esquinas
  static const _margen = 16.0;

  @override
  Widget build(BuildContext context) {
    final indice = opciones.indexWhere((o) => o.ruta == rutaActual);
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: indice.toDouble()),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            builder: (context, posicion, menu) => CustomPaint(
              painter: _Barra(
                posicion: indice < 0 ? null : posicion,
                cantidad: opciones.length,
                color: oscuro ? AppColors.superficieOscura : AppColors.morado,
                colorPunto: oscuro ? AppColors.blanco : AppColors.morado,
              ),
              child: menu,
            ),
            child: SizedBox(
              height: _alto,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _margen),
                child: Row(
                  children: [
                    for (final (i, opcion) in opciones.indexed)
                      Expanded(
                        child: _Opcion(
                          opcion: opcion,
                          elegida: i == indice,
                          onTap: () => onIr(opcion.ruta),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.opcion,
    required this.elegida,
    required this.onTap,
  });

  final OpcionMenu opcion;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final color = elegida
        ? AppColors.blanco
        : (oscuro ? AppColors.gris : AppColors.lilaClaro);

    return Semantics(
      button: true,
      selected: elegida,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(opcion.icono, color: color, size: 25),
              const SizedBox(height: 2),
              // Si el texto no cabe, se hace más pequeño
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  opcion.titulo,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: elegida ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Barra extends CustomPainter {
  const _Barra({
    required this.posicion,
    required this.cantidad,
    required this.color,
    required this.colorPunto,
  });

  // Qué opción está marcada. A media animación queda entre dos (p. ej. 1.4)
  final double? posicion;
  final int cantidad;
  final Color color;
  final Color colorPunto;

  static const _radio = 24.0;
  static const _mitadCurva = 30.0;
  static const _fondoCurva = 17.0;

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()..color = color;
    final ancho = size.width;
    final alto = size.height;
    final lugar = posicion;

    if (lugar == null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(_radio),
        ),
        pincel,
      );
      return;
    }

    // Centro de la opción
    const margen = MenuInferior._margen;
    final x = margen + (ancho - margen * 2) * (lugar + 0.5) / cantidad;

    final forma = Path()
      ..moveTo(_radio, 0)
      ..lineTo(x - _mitadCurva, 0)
      // Baja hasta el fondo de la curva y vuelve a subir
      ..cubicTo(x - 16, 0, x - 16, _fondoCurva, x, _fondoCurva)
      ..cubicTo(x + 16, _fondoCurva, x + 16, 0, x + _mitadCurva, 0)
      ..lineTo(ancho - _radio, 0)
      ..quadraticBezierTo(ancho, 0, ancho, _radio)
      ..lineTo(ancho, alto - _radio)
      ..quadraticBezierTo(ancho, alto, ancho - _radio, alto)
      ..lineTo(_radio, alto)
      ..quadraticBezierTo(0, alto, 0, alto - _radio)
      ..lineTo(0, _radio)
      ..quadraticBezierTo(0, 0, _radio, 0)
      ..close();

    canvas.drawPath(forma, pincel);
    canvas.drawCircle(Offset(x, 4), 6, Paint()..color = colorPunto);
  }

  @override
  bool shouldRepaint(_Barra anterior) =>
      anterior.posicion != posicion ||
      anterior.cantidad != cantidad ||
      anterior.color != color ||
      anterior.colorPunto != colorPunto;
}
