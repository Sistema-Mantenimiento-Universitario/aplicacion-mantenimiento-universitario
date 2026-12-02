import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'logo_uaa.dart';
import 'menu_principal.dart';

// Menú de la computadora
class MenuLateral extends StatelessWidget {
  const MenuLateral({
    super.key,
    required this.opciones,
    required this.rutaActual,
    required this.onIr,
    required this.onCerrarSesion,
  });

  final List<OpcionMenu> opciones;
  final String? rutaActual;
  final ValueChanged<String> onIr;
  final VoidCallback onCerrarSesion;

  static const _ancho = 116.0;
  static const _altoLogo = 128.0;
  static const _altoOpcion = 72.0;

  @override
  Widget build(BuildContext context) {
    final fondo = Theme.of(context).scaffoldBackgroundColor;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final indice = opciones.indexWhere((o) => o.ruta == rutaActual);

    return Material(
      color: fondo,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: oscuro ? AppColors.superficieOscura : AppColors.morado,
              child: LayoutBuilder(
                builder: (context, limites) {
                  // Si la ventana es muy baja, el menú se puede desplazar
                  final alto = max(
                    limites.maxHeight,
                    _altoLogo + _altoOpcion * (opciones.length + 1) + 16,
                  );
                  return SingleChildScrollView(
                    child: SizedBox(
                      width: _ancho,
                      height: alto,
                      child: _contenido(indice, fondo, oscuro),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenido(int indice, Color fondo, bool oscuro) {
    return TweenAnimationBuilder<double>(
      // La marca se desliza hasta la opción elegida
      tween: Tween(end: indice.toDouble()),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      builder: (context, posicion, _) => CustomPaint(
        painter: indice < 0
            ? null
            : _Marca(
                arriba: _altoLogo + posicion * _altoOpcion,
                alto: _altoOpcion,
                color: oscuro ? AppColors.moradoApagado : fondo,
                pastilla: oscuro,
              ),
        child: Column(
          children: [
            const SizedBox(
              height: _altoLogo,
              child: Center(child: LogoUaa(alto: 72, color: AppColors.blanco)),
            ),
            for (final (i, opcion) in opciones.indexed)
              _Opcion(
                icono: opcion.icono,
                titulo: opcion.titulo,
                elegida: i == indice,
                // 1 si la marca está encima, 0 si está lejos
                cercania: indice < 0 ? 0 : max(0, 1 - (i - posicion).abs()),
                onTap: () => onIr(opcion.ruta),
              ),
            const Spacer(),
            _Opcion(
              icono: Icons.logout,
              titulo: 'Cerrar sesión',
              elegida: false,
              cercania: 0,
              onTap: onCerrarSesion,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.elegida,
    required this.onTap,
    required this.cercania,
  });

  final IconData icono;
  final String titulo;
  final bool elegida;
  final VoidCallback onTap;
  final double cercania;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final color = Color.lerp(
      oscuro ? AppColors.gris : AppColors.blanco,
      oscuro ? AppColors.blanco : AppColors.morado,
      cercania,
    );

    return Semantics(
      button: true,
      selected: elegida,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: MenuLateral._altoOpcion,
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icono, color: color, size: 26),
              const SizedBox(height: 4),
              Text(
                titulo,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.2),
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  height: 1.15,
                  fontWeight: elegida ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Marca extends CustomPainter {
  const _Marca({
    required this.arriba,
    required this.alto,
    required this.color,
    required this.pastilla,
  });

  final double arriba;
  final double alto;
  final Color color;
  final bool pastilla;

  @override
  void paint(Canvas canvas, Size size) {
    if (pastilla) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(12, arriba + 4, size.width - 24, alto - 8),
          const Radius.circular(20),
        ),
        Paint()..color = color,
      );
      return;
    }

    const curva = 20.0; // curvas hacia afuera, en el borde derecho
    const radio = Radius.circular(28); // esquinas de la izquierda
    const izquierda = 10.0;
    final derecha = size.width;
    final abajo = arriba + alto;

    final forma = Path()
      ..moveTo(derecha, arriba - curva)
      ..quadraticBezierTo(derecha, arriba, derecha - curva, arriba)
      ..lineTo(izquierda + radio.x, arriba)
      ..arcToPoint(
        Offset(izquierda, arriba + radio.y),
        radius: radio,
        clockwise: false,
      )
      ..lineTo(izquierda, abajo - radio.y)
      ..arcToPoint(
        Offset(izquierda + radio.x, abajo),
        radius: radio,
        clockwise: false,
      )
      ..lineTo(derecha - curva, abajo)
      ..quadraticBezierTo(derecha, abajo, derecha, abajo + curva)
      ..close();

    canvas.drawPath(forma, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Marca anterior) =>
      anterior.arriba != arriba ||
      anterior.color != color ||
      anterior.pastilla != pastilla;
}
