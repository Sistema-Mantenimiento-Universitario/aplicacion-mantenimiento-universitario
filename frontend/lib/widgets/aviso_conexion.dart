import 'package:flutter/material.dart';

import '../data/cliente_con_cache.dart';

/// Aviso de "Sin conexión" arriba de todas las pantallas .
/// Se coloca en `MaterialApp.builder` de main.dart
class AvisoConexion extends StatelessWidget {
  const AvisoConexion({super.key, required this.child});

  final Widget child;

  static String _fecha(DateTime f) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(f.day)}/${dos(f.month)} a las ${dos(f.hour)}:${dos(f.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    // La estructura es siempre la misma (aviso arriba + pantalla abajo)
    // para no reiniciar la navegación cuando aparece o desaparece el aviso
    return ValueListenableBuilder<EstadoConexion>(
      valueListenable: estadoConexion,
      child: child,
      builder: (context, estado, pantalla) => Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: estado.sinConexion
                ? _Barra(estado: estado)
                : const SizedBox(width: double.infinity),
          ),
          Expanded(
            // Con el aviso visible, él ya ocupa la barra de estado
            child: MediaQuery.removePadding(
              context: context,
              removeTop: estado.sinConexion,
              child: pantalla!,
            ),
          ),
        ],
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra({required this.estado});

  final EstadoConexion estado;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final datosDel = estado.datosDel;
    final texto = datosDel == null
        ? 'Sin conexión con el servidor'
        : 'Sin conexión   Mostrando datos guardados el '
              '${AvisoConexion._fecha(datosDel)}';

    return Material(
      color: colores.error,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              Icon(Icons.wifi_off, color: colores.onError, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(texto, style: TextStyle(color: colores.onError)),
              ),
              TextButton(
                onPressed: solicitarRecarga,
                style: TextButton.styleFrom(foregroundColor: colores.onError),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
