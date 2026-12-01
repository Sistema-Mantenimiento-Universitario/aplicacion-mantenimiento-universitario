import 'package:flutter/material.dart';

import '../models/incidencia.dart';
import 'estado_chip.dart';

// Lista corta de incidencias para la pantalla principal
class IncidenciasInicio extends StatelessWidget {
  const IncidenciasInicio({
    super.key,
    required this.titulo,
    required this.incidencias,
    required this.onAbrir,
    required this.onVerTodas,
  });

  final String titulo;
  final Future<List<Incidencia>> incidencias;
  final ValueChanged<Incidencia> onAbrir;
  final VoidCallback onVerTodas;

  @override
  Widget build(BuildContext context) {
    final linea = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                titulo,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(onPressed: onVerTodas, child: const Text('Ver todas')),
          ],
        ),
        const SizedBox(height: 4),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: FutureBuilder<List<Incidencia>>(
            future: incidencias,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return const _Texto('No se pudieron cargar las incidencias');
              }
              final lista = snap.data ?? const [];
              if (lista.isEmpty) return const _Texto('No hay incidencias');

              return Column(
                children: [
                  for (final (i, incidencia) in lista.indexed) ...[
                    if (i > 0) Divider(height: 1, color: linea),
                    _Renglon(
                      incidencia: incidencia,
                      onTap: () => onAbrir(incidencia),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Texto extends StatelessWidget {
  const _Texto(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(texto, textAlign: TextAlign.center),
  );
}

class _Renglon extends StatelessWidget {
  const _Renglon({required this.incidencia, required this.onTap});

  final Incidencia incidencia;
  final VoidCallback onTap;

  static String _fecha(DateTime f) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(f.day)}/${dos(f.month)}/${f.year}';
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    incidencia.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textos.bodyLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${incidencia.categoria.nombre} · '
                    '${_fecha(incidencia.fechaCreacion)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textos.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            EstadoChip(estado: incidencia.estado),
          ],
        ),
      ),
    );
  }
}
