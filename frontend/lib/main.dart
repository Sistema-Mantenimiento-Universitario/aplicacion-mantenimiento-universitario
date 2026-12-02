import 'package:flutter/material.dart';

import 'data/auth_fake_repository.dart';
import 'data/preferencias_storage.dart';
import 'data/auth_repository.dart';
import 'data/cliente_con_cache.dart';
import 'data/incidencias_fake_repository.dart';
import 'data/incidencias_repository.dart';
import 'data/sesion_controller.dart';
import 'data/sesion_storage.dart';
import 'models/incidencia.dart';
import 'models/usuario.dart';
import 'pages/editar_incidencia_page.dart';
import 'pages/detalle_incidencia_page.dart';
import 'pages/formulario_incidencia_page.dart';
import 'pages/home_page.dart';
import 'pages/listado_incidencias_page.dart';
import 'pages/login_page.dart';
import 'pages/panel_operador_page.dart';
import 'pages/perfil_page.dart';
import 'pages/rutas.dart';
import 'services/servicio_agitado.dart';
import 'theme/app_theme.dart';
import 'widgets/aviso_conexion.dart';
import 'widgets/menu_principal.dart';

// URL base de la API (docs/api.md). Incluye el prefijo /api.
// Para usar un backend local: --dart-define=API_URL=http://localhost:3000/api
const String kApiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://aplicacion-mantenimiento-universitario-production.up.railway.app/api',
);

// true: backend real. false: datos simulados:
// flutter run -d chrome --dart-define=API_REAL=false
const bool kUsarApiReal = bool.fromEnvironment('API_REAL', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carga el tema guardado antes de mostrar la app
  await iniciarPreferenciaTema();
  runApp(
    MyApp(
      servicioAgitado: ServicioAgitado.disponible ? ServicioAgitado() : null,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authRepository,
    this.sesionStorage,
    this.crearIncidenciasRepository,
    this.servicioAgitado,
  });

  /// Permiten inyectar dependencias (las usan las pruebas).
  final AuthRepository? authRepository;
  final SesionStorage? sesionStorage;
  final IncidenciasRepository Function(Usuario usuario)?
  crearIncidenciasRepository;
  final ServicioAgitado? servicioAgitado; // Acelerómetro para recargar al agitar el celular (null: sin agitado)

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final SesionController _sesion;
  final _navegador = GlobalKey<NavigatorState>();
  final _observador = ObservadorRuta();

  @override
  void initState() {
    super.initState();
    _sesion = SesionController(
      auth:
          widget.authRepository ??
          (kUsarApiReal
              ? ApiAuthRepository(baseUrl: kApiBaseUrl)
              : FakeAuthRepository()),
      storage: widget.sesionStorage ?? SesionStorage(),
    )..iniciar();
  }

  @override
  void dispose() {
    _sesion.dispose();
    super.dispose();
  }

  /// El token de la sesión se envía en las peticiones protegidas.
  IncidenciasRepository _incidenciasPara(Usuario usuario) =>
      widget.crearIncidenciasRepository?.call(usuario) ??
      (kUsarApiReal
          ? ApiIncidenciasRepository(
              baseUrl: kApiBaseUrl,
              token: usuario.token,
              // Guarda las consultas para mostrarlas sin conexión
              client: ClienteConCache(idUsuario: usuario.id),
            )
          : FakeIncidenciasRepository(
              idUsuario: usuario.id,
              esOperador: usuario.esOperador,
            ));

  // Las rutas internas escuchan la sesión. Al recargar la página en web,
  // la sesión todavía se está leyendo y la pantalla se actualiza al terminar
  Widget _conSesion(Widget Function(Usuario usuario) pantalla) {
    return ListenableBuilder(
      listenable: _sesion,
      builder: (context, _) => switch (_sesion.estado) {
        EstadoSesion.cargando => const _PantallaCarga(),
        EstadoSesion.sinSesion => LoginPage(
          onIniciarSesion: _sesion.iniciarSesion,
        ),
        EstadoSesion.conSesion => pantalla(_sesion.usuario!),
      },
    );
  }

  // Listado con el repositorio y el token de la sesión actual
  Widget _listado() => _conSesion(
    (usuario) => usuario.esOperador
        ? _panelDe(usuario)
        : ListadoIncidenciasPage(
            usuario: usuario,
            repositorio: _incidenciasPara(usuario),
            onSesionExpirada: _sesion.cerrarSesion,
            servicioAgitado: widget.servicioAgitado,
          ),
  );
  // Panel del operador
  Widget _panelOperador() => _conSesion(_panelDe);

  Widget _perfil() => _conSesion(
    (usuario) =>
        PerfilPage(usuario: usuario, onCerrarSesion: _sesion.cerrarSesion),
  );

  Widget _panelDe(Usuario usuario) => PanelOperadorPage(
    usuario: usuario,
    repositorio: _incidenciasPara(usuario),
    onSesionExpirada: _sesion.cerrarSesion,
    servicioAgitado: widget.servicioAgitado,
  );
  // Si la ruta recibe una Incidencia se abre en modo edición
  Widget _formulario(Object? argumento) {
    return _conSesion(
      (usuario) => FormularioIncidenciaPage(
        usuario: usuario,
        repositorio: _incidenciasPara(usuario),
        incidencia: argumento is Incidencia ? argumento : null,
        onSesionExpirada: _sesion.cerrarSesion,
      ),
    );
  }

  // Pantallas que se abren desde el menú. Las demás rutas null
  Route<Object?>? _rutaMenu(RouteSettings settings) {
    final Widget? pantalla = switch (settings.name) {
      Rutas.nuevaIncidencia => _formulario(settings.arguments),
      Rutas.misIncidencias => _listado(),
      Rutas.adminIncidencias => _panelOperador(),
      Rutas.perfil => _perfil(),
      _ => null,
    };
    if (pantalla == null) return null;
    return RutaMenu(settings: settings, builder: (_) => pantalla);
  }

  // Detalle y edición llevan el id en la URL (?id=5), así sobreviven
  // a recargar la página en web. Rutas desconocidas → null
  Route<Object?>? _rutaConId(RouteSettings settings) {
    final ruta = settings.name ?? '';
    final id = Rutas.idDe(ruta);
    final Widget? pantalla = switch (Rutas.base(ruta)) {
      Rutas.detalleIncidencia => _detalle(id),
      Rutas.editarIncidencia => _editar(id, settings.arguments),
      _ => null,
    };
    if (pantalla == null) return null;
    return MaterialPageRoute<Object?>(
      settings: settings,
      builder: (_) => pantalla,
    );
  }

  Widget _detalle(int? id) {
    if (id == null) return const IncidenciaNoIndicadaPage();
    return _conSesion(
      (usuario) => DetalleIncidenciaPage(
        usuario: usuario,
        repositorio: _incidenciasPara(usuario),
        idIncidencia: id,
        onSesionExpirada: _sesion.cerrarSesion,
      ),
    );
  }

  // Desde el detalle llega la incidencia; al recargar solo el id
  Widget _editar(int? id, Object? argumento) {
    final incidencia = argumento is Incidencia ? argumento : null;
    final idIncidencia = id ?? incidencia?.id;
    if (idIncidencia == null) return const IncidenciaNoIndicadaPage();
    return _conSesion(
      (usuario) => EditarIncidenciaPage(
        usuario: usuario,
        repositorio: _incidenciasPara(usuario),
        idIncidencia: idIncidencia,
        incidencia: incidencia,
        onSesionExpirada: _sesion.cerrarSesion,
      ),
    );
  }

  Widget _pantallaInicial() {
    switch (_sesion.estado) {
      case EstadoSesion.cargando:
        return const _PantallaCarga();
      case EstadoSesion.sinSesion:
        return LoginPage(onIniciarSesion: _sesion.iniciarSesion);
      case EstadoSesion.conSesion:
        final usuario = _sesion.usuario!;
        return HomePage(
          key: ValueKey(usuario.id),
          usuario: usuario,
          repositorio: _incidenciasPara(usuario),
          onCerrarSesion: _sesion.cerrarSesion,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: modoTema,
      builder: (context, modo, _) => MaterialApp(
        title: 'Mantenimiento universitario',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.claro,
        darkTheme: AppTheme.oscuro,
        themeMode: modo,
        navigatorKey: _navegador,
        navigatorObservers: [_observador],
        // Aviso de "Sin conexión" y menú alrededor de todas las pantallas
        builder: (context, pantalla) => AvisoConexion(
          child: MenuPrincipal(
            sesion: _sesion,
            observador: _observador,
            navegador: _navegador,
            child: pantalla ?? const SizedBox.shrink(),
          ),
        ),
        // La raíz escucha la sesión: login, carga o pantalla principal.
        home: ListenableBuilder(
          listenable: _sesion,
          builder: (context, _) => _pantallaInicial(),
        ),
        onGenerateRoute: (settings) =>
          _rutaMenu(settings) ?? _rutaConId(settings),
      ),
    );
  }
}

class _PantallaCarga extends StatelessWidget {
  const _PantallaCarga();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
