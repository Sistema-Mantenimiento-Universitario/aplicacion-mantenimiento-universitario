import 'package:flutter/material.dart';

import '../data/cliente_con_cache.dart';
import '../data/incidencias_repository.dart';
import '../models/usuario.dart';
import '../models/estado_incidencia.dart';
import '../models/incidencia.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_bienvenida.dart';
import '../widgets/logo_uaa.dart';
import '../widgets/grafica_estados.dart';
import '../widgets/incidencias_inicio.dart';
import 'rutas.dart';
import '../widgets/menu_principal.dart';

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
  late Future<List<Incidencia>> _destacadas;

  @override
  void initState() {
    super.initState();
    _resumen = _pedirResumen();
    _destacadas = _pedirDestacadas();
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
      _destacadas = _pedirDestacadas();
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

  // Al usuario le muestra las más recientes y al Operador las pendientes más antiguas
  Future<List<Incidencia>> _pedirDestacadas() async {
    final esOperador = widget.usuario.esOperador;
    final incidencias = await widget.repositorio.obtenerIncidencias(
      estado: esOperador ? EstadoIncidencia.pendiente : null,
    );
    final ordenadas = List.of(incidencias)
      ..sort((a, b) => a.fechaCreacion.compareTo(b.fechaCreacion));
    return (esOperador ? ordenadas : ordenadas.reversed).take(4).toList();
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
          color: AppColors.lilaClaro,
          sobreColor: AppColors.blanco,
          borde: AppColors.morado,
        ),
      ];
    }
    return const [
      _Acceso(
        icono: Icons.add_circle_outline,
        titulo: 'Nueva incidencia',
        subtitulo: 'Reporta un problema',
        ruta: Rutas.nuevaIncidencia,
        color: AppColors.lilaClaro,
        sobreColor: AppColors.moradoOscuro,
        borde: AppColors.morado,
      ),
      _Acceso(
        icono: Icons.list_alt_outlined,
        titulo: 'Mis incidencias',
        subtitulo: 'Consulta el estado de tus reportes',
        ruta: Rutas.misIncidencias,
        color: AppColors.amarilloClaro,
        sobreColor: AppColors.texto,
        borde: AppColors.amarillo,
      ),
    ];
  }

  // A partir de este ancho la lista y la gráfica van en una columna derecha
  static const _anchoDosColumnas = 1000.0;
  // Entre este ancho y el anterior, la lista y la gráfica van lado a lado
  static const _anchoTablet = 700.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _encabezado(context),
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: LayoutBuilder(
          builder: (context, limites) {
            final dosColumnas = limites.maxWidth >= _anchoDosColumnas;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (dosColumnas)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _principal(context),
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(width: 360, child: _columnaDerecha(context)),
                    ],
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _principal(context),
                      ),
                      const SizedBox(height: 24),
                      _listaYGrafica(limites.maxWidth),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  AppBar _encabezado(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final conMenuLateral =
        MediaQuery.sizeOf(context).width >= MenuPrincipal.anchoLateral;

    return AppBar(
      toolbarHeight: conMenuLateral ? 76 : null,
      title: conMenuLateral
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inicio',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Sistema de mantenimiento universitario',
                  style: textos.bodySmall,
                ),
              ],
            )
          : const Row(
              children: [
                LogoUaa(alto: 40),
                SizedBox(width: 12),
                Text('Inicio'),
              ],
            ),
      actions: [
        const BotonTema(),
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh),
          onPressed: _cargar,
        ),
        if (conMenuLateral)
          TextButton.icon(
            onPressed: () => _ir(Rutas.perfil),
            icon: CircleAvatar(
              radius: 18,
              child: Text(widget.usuario.nombre.characters.first.toUpperCase()),
            ),
            label: Text(widget.usuario.nombre),
          )
        else
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _ir(Rutas.perfil),
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  // Banner, resumen y accesos
  List<Widget> _principal(BuildContext context) {
    final titulo = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);

    return [
      FutureBuilder<Map<String, int>>(
        future: _resumen,
        builder: (context, snap) => BannerBienvenida(
          usuario: widget.usuario,
          conteo: snap.data,
          onPresionar: () => _ir(
            widget.usuario.esOperador
                ? Rutas.adminIncidencias
                : Rutas.nuevaIncidencia,
          ),
        ),
      ),
      const SizedBox(height: 24),
      Text('Resumen de incidencias', style: titulo),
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
      Text('Accesos', style: titulo),
      const SizedBox(height: 8),
      _Accesos(accesos: _accesos, onAbrir: _ir),
    ];
  }

  Widget _lista() => IncidenciasInicio(
    titulo: widget.usuario.esOperador
        ? 'Más antiguas sin atender'
        : 'Últimas incidencias',
    incidencias: _destacadas,
    onAbrir: (incidencia) => _ir(Rutas.detalle(incidencia.id)),
    onVerTodas: () => _ir(
      widget.usuario.esOperador ? Rutas.adminIncidencias : Rutas.misIncidencias,
    ),
  );

  Widget _grafica() => FutureBuilder<Map<String, int>>(
    future: _resumen,
    builder: (context, snap) => GraficaEstados(conteo: snap.data ?? const {}),
  );

  // En el celular solo va la lista, en tablet cabe también la gráfica
  Widget _listaYGrafica(double ancho) {
    if (ancho < _anchoTablet) return _lista();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _lista()),
        const SizedBox(width: 24),
        Expanded(child: _grafica()),
      ],
    );
  }

  Widget _columnaDerecha(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_lista(), const SizedBox(height: 20), _grafica()],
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
    required this.color,
    required this.sobreColor,
    required this.borde,
  });
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final String ruta;

  final Color color;
  final Color sobreColor;
  final Color borde;
}

class _Accesos extends StatelessWidget {
  const _Accesos({required this.accesos, required this.onAbrir});

  final List<_Acceso> accesos;
  final ValueChanged<String> onAbrir;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        // Si las tarjetas quedan angostas, solo muestran ícono y título
        final compacto = limites.maxWidth / accesos.length < 360;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, acceso) in accesos.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: _TarjetaAcceso(
                    acceso: acceso,
                    compacto: compacto,
                    onTap: () => onAbrir(acceso.ruta),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TarjetaAcceso extends StatelessWidget {
  const _TarjetaAcceso({
    required this.acceso,
    required this.compacto,
    required this.onTap,
  });

  final _Acceso acceso;
  final bool compacto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final borde = oscuro ? AppColors.bordeOscuro : acceso.borde;
    final fondoIcono = oscuro
        ? Color.alphaBlend(
            acceso.borde.withValues(alpha: 0.25),
            AppColors.superficieOscura,
          )
        : acceso.color;
    final colorIcono = oscuro
        ? Color.lerp(acceso.borde, AppColors.blanco, 0.4)
        : acceso.sobreColor;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borde, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compacto ? 12 : 20),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(compacto ? 8 : 12),
                decoration: BoxDecoration(
                  color: fondoIcono,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  acceso.icono,
                  color: colorIcono,
                  size: compacto ? 22 : 30,
                ),
              ),
              SizedBox(width: compacto ? 10 : 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acceso.titulo,
                      style: (compacto ? textos.titleSmall : textos.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (!compacto) ...[
                      const SizedBox(height: 4),
                      Text(acceso.subtitulo, style: textos.bodyMedium),
                    ],
                  ],
                ),
              ),
              if (!compacto) const Icon(Icons.arrow_forward),
            ],
          ),
        ),
      ),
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
            // 2 columnas en teléfono y hasta 5 en computadora.
            final columnas = (constraints.maxWidth / 145)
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
