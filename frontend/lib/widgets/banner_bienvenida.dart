import 'package:flutter/material.dart';

import '../models/usuario.dart';
import '../theme/app_theme.dart';

// Saludo de la pantalla principal con el mensaje y el botón de cada rol
class BannerBienvenida extends StatelessWidget {
  const BannerBienvenida({
    super.key,
    required this.usuario,
    required this.conteo,
    required this.onPresionar,
  });

  final Usuario usuario;

  // Incidencias por estado. Es null mientras carga o si hubo un error
  final Map<String, int>? conteo;

  final VoidCallback onPresionar;

  static const _anchoAmplio = 640.0;

  static const _fondoClaro = Color(0xFFFCF3D4);
  static const _fondoOscuro = Color(0xFF28223C);

  String get _mensaje {
    final datos = conteo;
    if (datos == null) return 'Sistema de mantenimiento universitario';

    final pendientes = datos['pendiente'] ?? 0;
    final enProceso = datos['en_proceso'] ?? 0;

    if (usuario.esOperador) {
      return pendientes == 0
          ? 'No hay incidencias por asignar.'
          : 'Hay ${_cuantas(pendientes)} por asignar y $enProceso en proceso.';
    }
    return pendientes + enProceso == 0
        ? '¿Viste una falla? Repórtala aquí.'
        : 'Tienes ${_cuantas(enProceso)} en proceso y $pendientes por atender.';
  }

  static String _cuantas(int cantidad) =>
      cantidad == 1 ? '1 incidencia' : '$cantidad incidencias';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final amplio = limites.maxWidth >= _anchoAmplio;
        final oscuro = Theme.of(context).brightness == Brightness.dark;

        return Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: amplio ? 220 : 200),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: oscuro ? _fondoOscuro : _fondoClaro,
            borderRadius: BorderRadius.circular(amplio ? 36 : 24),
          ),
          foregroundDecoration: oscuro
              ? BoxDecoration(
                  border: Border.all(color: AppColors.bordeOscuro),
                  borderRadius: BorderRadius.circular(amplio ? 36 : 24),
                )
              : null,
          child: Stack(
            children: [
              Positioned(
                right: amplio ? 0 : -20,
                bottom: 0,
                child: Image.asset(
                  oscuro
                      ? 'assets/images/bienvenida_oscuro.jpg'
                      : 'assets/images/bienvenida_claro.jpg',
                  height: amplio ? 220 : 150,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
              Padding(
                padding: EdgeInsets.all(amplio ? 28 : 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    // En celular el texto deja libre el lugar de la mascota
                    maxWidth: limites.maxWidth * (amplio ? 0.45 : 0.65),
                  ),
                  child: _texto(context, oscuro),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _texto(BuildContext context, bool oscuro) {
    final textos = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '¡Hola, ${usuario.nombre.split(' ').first}!',
              style: textos.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: oscuro ? AppColors.blanco : AppColors.moradoOscuro,
              ),
            ),
            _EtiquetaRol(usuario: usuario),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _mensaje,
          style: textos.bodyLarge?.copyWith(
            color: oscuro ? AppColors.lilaClaro : AppColors.texto,
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onPresionar,
          icon: Icon(usuario.esOperador ? Icons.schedule : Icons.add, size: 20),
          label: Text(
            usuario.esOperador ? 'Ver incidencias' : 'Reportar incidencia',
          ),
        ),
      ],
    );
  }
}

class _EtiquetaRol extends StatelessWidget {
  const _EtiquetaRol({required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.lilaClaro,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            usuario.esOperador ? Icons.support_agent : Icons.person,
            size: 16,
            color: AppColors.texto,
          ),
          const SizedBox(width: 6),
          Text(
            usuario.rol.etiqueta,
            style: const TextStyle(fontSize: 13, color: AppColors.texto),
          ),
        ],
      ),
    );
  }
}
