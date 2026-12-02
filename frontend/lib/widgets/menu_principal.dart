import 'package:flutter/material.dart';

import '../data/cliente_con_cache.dart';
import '../data/sesion_controller.dart';
import '../models/usuario.dart';
import '../pages/perfil_page.dart';
import '../pages/rutas.dart';
import 'menu_lateral.dart';
import 'menu_inferior.dart';

class OpcionMenu {
  const OpcionMenu(this.icono, this.titulo, this.ruta);

  final IconData icono;
  final String titulo;
  final String ruta;

  // Cada rol ve solo sus opciones. El permiso real lo valida el backend
  static List<OpcionMenu> de(Usuario usuario) => [
    const OpcionMenu(Icons.home_outlined, 'Inicio', Rutas.inicio),
    if (usuario.esOperador)
      const OpcionMenu(
        Icons.admin_panel_settings_outlined,
        'Administrar',
        Rutas.adminIncidencias,
      ),
    if (!usuario.esOperador)
      const OpcionMenu(
        Icons.add_circle_outline,
        'Nueva',
        Rutas.nuevaIncidencia,
      ),
    if (!usuario.esOperador)
      const OpcionMenu(
        Icons.list_alt_outlined,
        'Incidencias',
        Rutas.misIncidencias,
      ),
    const OpcionMenu(Icons.person_outline, 'Perfil', Rutas.perfil),
  ];
}

// Las pantallas del menú se abren y se cierran sin animación
class RutaMenu extends MaterialPageRoute<Object?> {
  RutaMenu({required super.builder, super.settings});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

// Avisa qué pantalla está abierta, para marcarla en el menú
class ObservadorRuta extends NavigatorObserver {
  final ValueNotifier<String?> actual = ValueNotifier(null);

  Route<dynamic>? _arriba;

  String? get nombre => _arriba?.settings.name;

  void _cambiar(Route<dynamic>? ruta) {
    // Los diálogos y las hojas no cambian la pantalla
    if (ruta is! PageRoute) return;
    _arriba = ruta;
    // Se espera a que termine el cuadro: No se puede redibujar a la mitad
    WidgetsBinding.instance.addPostFrameCallback((_) => actual.value = nombre);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _cambiar(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _arriba) _cambiar(previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _arriba) _cambiar(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == _arriba) _cambiar(newRoute);
  }
}

class MenuPrincipal extends StatelessWidget {
  const MenuPrincipal({
    super.key,
    required this.sesion,
    required this.observador,
    required this.navegador,
    required this.child,
  });

  final SesionController sesion;
  final ObservadorRuta observador;
  final GlobalKey<NavigatorState> navegador;
  final Widget child;

  // A partir de este ancho el menú va a un lado
  static const anchoLateral = 900.0;

  // El detalle, la edición y el login no llevan menú
  static const _conMenu = {
    Rutas.inicio,
    Rutas.nuevaIncidencia,
    Rutas.misIncidencias,
    Rutas.adminIncidencias,
    Rutas.perfil,
  };

  Future<void> _ir(String ruta) async {
    final nav = navegador.currentState;
    if (nav == null || ruta == observador.nombre) return;

    if (ruta == Rutas.inicio) {
      nav.popUntil((r) => r.isFirst);
      return;
    }
    // Siempre queda el inicio debajo, sin acumular pantallas
    await nav.pushNamedAndRemoveUntil(ruta, (r) => r.isFirst);
    // Al regresar al inicio se actualizan sus datos
    if (observador.nombre == Rutas.inicio) solicitarRecarga();
  }

  Future<void> _cerrarSesion() async {
    final contexto = navegador.currentContext;
    if (contexto == null || !await confirmarCerrarSesion(contexto)) return;
    navegador.currentState?.popUntil((r) => r.isFirst);
    await sesion.cerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([sesion, observador.actual]),
      builder: (context, _) {
        final ruta = observador.actual.value;
        final usuario = sesion.estado == EstadoSesion.conSesion
            ? sesion.usuario
            : null;
        final visible = usuario != null && _conMenu.contains(ruta);
        final ancho = MediaQuery.sizeOf(context).width;
        final lateral = visible && ancho >= anchoLateral;
        // Con el teclado abierto se oculta para no quitar espacio
        final inferior =
            visible && !lateral && MediaQuery.viewInsetsOf(context).bottom == 0;

        return Row(
          children: [
            if (lateral)
              MenuLateral(
                opciones: OpcionMenu.de(usuario),
                rutaActual: _rutaMarcada(usuario, ruta),
                onIr: _ir,
                onCerrarSesion: _cerrarSesion,
              )
            else
              const SizedBox.shrink(),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    // El menú ya deja libre la parte de abajo de la pantalla
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: inferior,
                      child: child,
                    ),
                  ),
                  if (inferior)
                    MenuInferior(
                      opciones: OpcionMenu.de(usuario),
                      rutaActual: _rutaMarcada(usuario, ruta),
                      onIr: _ir,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // El operador ve su panel aunque entre por la ruta del usuario
  static String? _rutaMarcada(Usuario usuario, String? ruta) =>
      usuario.esOperador && ruta == Rutas.misIncidencias
      ? Rutas.adminIncidencias
      : ruta;
}
