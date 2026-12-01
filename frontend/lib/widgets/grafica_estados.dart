import 'dart:math';

import 'package:flutter/material.dart';

import '../models/estado_incidencia.dart';
import '../theme/app_theme.dart';

// Gráfica de dona con las incidencias por estado
class GraficaEstados extends StatelessWidget {
  const GraficaEstados({super.key, required this.conteo});

  final Map<String, int> conteo;

  static Color _color(EstadoIncidencia estado) => switch (estado) {
    EstadoIncidencia.pendiente => AppColors.amarillo,
    EstadoIncidencia.asignada => AppColors.morado,
    EstadoIncidencia.enProceso => const Color(0xFFF5DF9B),
    EstadoIncidencia.finalizada => AppColors.verde,
    EstadoIncidencia.cancelada => AppColors.gris,
  };

  int _cantidad(EstadoIncidencia estado) => conteo[estado.valorIncidencia] ?? 0;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final total = EstadoIncidencia.values.fold(0, (t, e) => t + _cantidad(e));
    if (total == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Por estado',
          style: textos.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 120,
                  // Al aparecer, la dona se va dibujando
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOut,
                    builder: (context, avance, centro) => CustomPaint(
                      painter: _Dona(
                        partes: [
                          for (final e in EstadoIncidencia.values)
                            (_cantidad(e) / total, _color(e)),
                        ],
                        avance: avance,
                      ),
                      child: centro,
                    ),
                    child: Center(
                      child: Text(
                        '$total',
                        style: textos.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      for (final e in EstadoIncidencia.values)
                        _Leyenda(
                          color: _color(e),
                          texto: e.etiqueta,
                          cantidad: _cantidad(e),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({
    required this.color,
    required this.texto,
    required this.cantidad,
  });

  final Color color;
  final String texto;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(texto)),
          Text(
            '$cantidad',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _Dona extends CustomPainter {
  const _Dona({required this.partes, required this.avance});

  // Proporción (de 0 a 1) y color de cada estado
  final List<(double, Color)> partes;

  // De 0 a 1: Qué tanto de la dona se ha dibujado
  final double avance;

  static const _grosor = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(_grosor / 2);
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _grosor;

    // Empieza arriba y avanza en el sentido del reloj
    var inicio = -pi / 2;
    for (final (proporcion, color) in partes) {
      final angulo = proporcion * 2 * pi * avance;
      canvas.drawArc(area, inicio, angulo, false, pincel..color = color);
      inicio += angulo;
    }
  }

  @override
  bool shouldRepaint(_Dona anterior) =>
      anterior.avance != avance || anterior.partes != partes;
}
