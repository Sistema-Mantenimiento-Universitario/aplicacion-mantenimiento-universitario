import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'estado_chip.dart';

// Opción de un filtro. Si es un estado, lleva su ícono en un círculo
// con sus colores. La elegida se marca en lila con el texto morado
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({
    super.key,
    required this.texto,
    required this.elegido,
    required this.onTap,
    this.estilo,
  });

  final String texto;
  final bool elegido;
  final VoidCallback onTap;
  final EstiloEstado? estilo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final principal = theme.colorScheme.primary;
    final oscuro = theme.brightness == Brightness.dark;
    final e = estilo;

    return Semantics(
      button: true,
      selected: elegido,
      child: Material(
        color: elegido
            ? principal.withValues(alpha: 0.12)
            : theme.colorScheme.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: elegido
                ? principal
                : (oscuro ? AppColors.bordeOscuro : AppColors.gris),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(e == null ? 14 : 6, 6, 14, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (e != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: e.fondo,
                      shape: BoxShape.circle,
                      border: Border.all(color: e.borde),
                    ),
                    child: Icon(e.icono, size: 14, color: e.texto),
                  ),
                Text(
                  texto,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: elegido ? principal : null,
                    fontWeight: elegido ? FontWeight.bold : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
