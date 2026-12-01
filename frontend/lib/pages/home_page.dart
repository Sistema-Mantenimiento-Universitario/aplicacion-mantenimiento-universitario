import 'package:flutter/material.dart';

import '../data/cliente_con_cache.dart';
import '../data/incidencias_repository.dart';
import '../models/usuario.dart';
import '../theme/app_theme.dart';
import '../widgets/logo_uaa.dart';
import 'rutas.dart';
import 'perfil_page.dart';

///  Pantalla principal según el rol.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.usuario,
    required this.repositorio,
    this.onCerrarSesion,
  });

  final Usuario usuario;
  final IncidenciasRepository repositorio;
  final VoidCallback? onCerrarSesion;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<Map<String, int>> _resumen;

  @override
  void initState() {
    super.initState();
    _resumen = _pedirResumen();
    // "Reintentar" en el aviso de sin conexión
    solicitudRecarga.addListener(_cargar);
  }

  @override
  void dispose() {
    solicitudRecarga.removeListener(_cargar);
    super.dispose();
  }

  void _cargar() {
    setState(() {
      _resumen = _pedirResumen();
    });
  }

  Future<Map<String, int>> _pedirResumen() async {
    try {
      return await widget.repositorio.obtenerResumenPorEstado();
    } on ApiException catch (e) {
      if (e.sesionExpirada) widget.onCerrarSesion?.call();
      rethrow;
    }
  }

  void _abrirPerfil() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PerfilPage(
          usuario: widget.usuario,
          onCerrarSesion: widget.onCerrarSesion ?? () {},
        ),
      ),
    );
  }

  Future<void> _refrescar() async {
    _cargar();
    try {
      await _resumen;
    } catch (_) {
      // El error se muestra en el FutureBuilder.
    }
  }

  Future<void> _ir(String ruta) async {
    await Navigator.pushNamed(context, ruta, arguments: widget.usuario);
    // Al volver (p. ej. tras crear una incidencia) se actualiza el resumen.
    if (mounted) _cargar();
  }

  List<_Acceso> get _accesos {
    if (widget.usuario.esOperador) {
      return const [
        _Acceso(
          icono: Icons.admin_panel_settings_outlined,
          titulo: 'Administración de incidencias',
          subtitulo: 'Revisa, asigna y cambia el estado de las incidencias',
          ruta: Rutas.adminIncidencias,
        ),
      ];
    }
    return const [
      _Acceso(
        icono: Icons.add_circle_outline,
        titulo: 'Nueva incidencia',
        subtitulo: 'Reporta un problema',
        ruta: Rutas.nuevaIncidencia,
      ),
      _Acceso(
        icono: Icons.list_alt_outlined,
        titulo: 'Mis incidencias',
        subtitulo: 'Consulta el estado de tus reportes',
        ruta: Rutas.misIncidencias,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [LogoUaa(alto: 40), SizedBox(width: 12), Text('Inicio')],
        ),
        actions: [
          const BotonTema(),
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _cargar,
          ),
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _abrirPerfil,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Saludo(usuario: widget.usuario),
            const SizedBox(height: 24),
            Text('Resumen de incidencias', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            FutureBuilder<Map<String, int>>(
              future: _resumen,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 140,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return _ErrorResumen(
                    mensaje: snap.error.toString(),
                    onReintentar: _cargar,
                  );
                }
                return _Resumen(conteo: snap.data ?? const {});
              },
            ),
            const SizedBox(height: 24),
            Text('Accesos', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final acceso in _accesos)
              Card(
                child: ListTile(
                  leading: Icon(
                    acceso.icono,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                  title: Text(acceso.titulo),
                  subtitle: Text(acceso.subtitulo),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _ir(acceso.ruta),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets auxiliares
// ---------------------------------------------------------------------------

class _Acceso {
  const _Acceso({
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.ruta,
  });
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final String ruta;
}

class _Saludo extends StatelessWidget {
  const _Saludo({required this.usuario});
  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          child: Text(
            usuario.nombre.isNotEmpty ? usuario.nombre[0].toUpperCase() : '?',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, ${usuario.nombre}',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Chip(
                label: Text(usuario.rol.etiqueta),
                avatar: Icon(
                  usuario.esOperador ? Icons.support_agent : Icons.person,
                  size: 18,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.conteo});
  final Map<String, int> conteo;

  @override
  Widget build(BuildContext context) {
    if (conteo.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No hay incidencias registradas')),
        ),
      );
    }

    final total = conteo.values.fold<int>(0, (a, b) => a + b);
    final estados = conteo.keys.toList()
      ..sort((a, b) {
        final c = _InfoEstado.de(a).orden.compareTo(_InfoEstado.de(b).orden);
        return c != 0 ? c : a.compareTo(b);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Total: $total', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            // Una tarjeta por cada ~170 px de ancho:
            // 2 columnas en teléfono y hasta 5 en computadora.
            final columnas = (constraints.maxWidth / 170)
                .floor()
                .clamp(2, 5)
                .toInt();
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: estados.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columnas,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 60, // alto fijo: no crece con el ancho
              ),
              itemBuilder: (context, i) => _TarjetaEstado(
                info: _InfoEstado.de(estados[i]),
                cantidad: conteo[estados[i]]!,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TarjetaEstado extends StatelessWidget {
  const _TarjetaEstado({required this.info, required this.cantidad});
  final _InfoEstado info;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final oscuro = theme.brightness == Brightness.dark;
    // En modo oscuro se usa un tinte del color de acento sobre la superficie.
    final fondo = oscuro
        ? Color.alphaBlend(
            info.acento.withValues(alpha: 0.18),
            AppColors.superficieOscura,
          )
        : info.fondo;
    return Card(
      margin: EdgeInsets.zero,
      color: fondo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: info.acento),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: info.acento,
              child: Icon(info.icono, size: 15, color: info.sobreAcento),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                info.etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$cantidad',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorResumen extends StatelessWidget {
  const _ErrorResumen({required this.mensaje, required this.onReintentar});
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(Icons.cloud_off, color: color, size: 32),
            const SizedBox(height: 8),
            Text(mensaje, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoEstado {
  const _InfoEstado({
    required this.etiqueta,
    required this.icono,
    required this.fondo,
    required this.acento,
    required this.sobreAcento,
    required this.orden,
  });

  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color acento;
  final Color sobreAcento;
  final int orden;

  static _InfoEstado de(String estado) {
    switch (estado) {
      case 'pendiente':
        return const _InfoEstado(
          etiqueta: 'Pendientes',
          icono: Icons.schedule,
          fondo: AppColors.amarilloClaro,
          acento: AppColors.amarillo,
          sobreAcento: AppColors.texto,
          orden: 0,
        );
      case 'asignada':
        return const _InfoEstado(
          etiqueta: 'Asignadas',
          icono: Icons.assignment_ind_outlined,
          fondo: AppColors.lilaSuave,
          acento: AppColors.morado,
          sobreAcento: AppColors.blanco,
          orden: 1,
        );
      case 'en_proceso':
        return const _InfoEstado(
          etiqueta: 'En proceso',
          icono: Icons.build_outlined,
          fondo: AppColors.blanco,
          acento: AppColors.amarillo,
          sobreAcento: AppColors.texto,
          orden: 2,
        );
      case 'finalizada':
        return const _InfoEstado(
          etiqueta: 'Finalizadas',
          icono: Icons.check,
          fondo: AppColors.verdeClaro,
          acento: AppColors.verde,
          sobreAcento: AppColors.texto,
          orden: 3,
        );
      case 'cancelada':
        return const _InfoEstado(
          etiqueta: 'Canceladas',
          icono: Icons.block,
          fondo: AppColors.grisClaro,
          acento: AppColors.gris,
          sobreAcento: AppColors.texto,
          orden: 4,
        );
      default:
        final texto = estado.replaceAll('_', ' ');
        return _InfoEstado(
          etiqueta: texto.isEmpty
              ? 'Sin estado'
              : texto[0].toUpperCase() + texto.substring(1),
          icono: Icons.label_outline,
          fondo: AppColors.blanco,
          acento: AppColors.lilaClaro,
          sobreAcento: AppColors.texto,
          orden: 99,
        );
    }
  }
}
