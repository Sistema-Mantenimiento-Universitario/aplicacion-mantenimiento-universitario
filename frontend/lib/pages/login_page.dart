import 'dart:math';

import 'package:flutter/material.dart';

import '../data/incidencias_repository.dart' show ApiException;
import '../theme/app_theme.dart';
import '../widgets/logo_uaa.dart';

///   Pantalla de inicio de sesión.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onIniciarSesion});

  /// Hace el login. Debe lanzar [ApiException] si falla.
  final Future<void> Function(String correo, String password) onIniciarSesion;

  /// Reglas de docs/api.md → Límites y validaciones de campos.
  static String? validarCorreo(String? valor) {
    final correo = (valor ?? '').trim();
    if (correo.isEmpty) return 'Escribe tu correo';
    if (correo.length < 5 ||
        correo.length > 150 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(correo)) {
      return 'Escribe un correo válido';
    }
    return null;
  }

  static String? validarPassword(String? valor) {
    final password = valor ?? '';
    if (password.isEmpty) return 'Escribe tu contraseña';
    if (password.length > 72) return 'La contraseña es demasiado larga';
    return null;
  }

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _password = TextEditingController();

  bool _ocultarPassword = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _enviando = true);
    try {
      await widget.onIniciarSesion(_correo.text.trim(), _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo iniciar sesión');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final oscuro = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // En pantallas anchas las figuras van dentro de la tarjeta y el
          // fondo es liso
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, medidas) => medidas.maxWidth >= _anchoWeb
                  ? ColoredBox(
                      // En oscuro, más oscuro que el panel de las figuras
                      color: oscuro
                          ? const Color(0xFF0E0E11)
                          : AppColors.lilaSuave,
                    )
                  : CustomPaint(painter: _FondoFranjas(oscuro: oscuro)),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, medidas) {
                // En pantallas anchas la tarjeta es horizontal
                final ancho = medidas.maxWidth >= _anchoWeb;
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24, ancho ? 24 : 72, 24, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: ancho ? 860 : 320),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            elevation: 12,
                            shadowColor: Colors.black,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: oscuro
                                  ? const BorderSide(
                                      color: AppColors.bordeOscuro,
                                    )
                                  : BorderSide.none,
                            ),
                            child: ancho
                                ? _tarjetaAncha(theme, oscuro)
                                : Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      56,
                                      24,
                                      24,
                                    ),
                                    child: _formulario(
                                      theme,
                                      oscuro,
                                      conEncabezado: true,
                                    ),
                                  ),
                          ),
                          if (!ancho)
                            Positioned(
                              top: -42,
                              child: _Avatar(oscuro: oscuro),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Botón de tema sobre el fondo, arriba a la derecha
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButtonTheme(
                  data: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.blanco,
                      backgroundColor: AppColors.texto.withValues(alpha: 0.8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  child: const BotonTema(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // A partir de este ancho la tarjeta es horizontal
  static const _anchoWeb = 720.0;

  // La imagen del logo mide 588 x 768, las letras están en la parte de abajo
  static const _altoLogo = 150.0;

  // Izquierda: las figuras con el logo y el título. Derecha: el formulario
  Widget _tarjetaAncha(ThemeData theme, bool oscuro) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 480),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _FondoFranjas(oscuro: oscuro)),
                  ),
                  Center(child: _encabezado(theme, oscuro, enPanel: true)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Iniciar sesión',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Escribe tu correo y contraseña',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _formulario(theme, oscuro, conEncabezado: false),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // enPanel: Sobre el panel morado de las figuras, con letras blancas
  Widget _encabezado(ThemeData theme, bool oscuro, {bool enPanel = false}) {
    final claro = oscuro || enPanel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Solo las letras "uaa" de la parte de abajo del logo, con una
        // franja lila en la "u"
        ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 0.29,
            child: Stack(
              children: [
                LogoUaa(
                  alto: _altoLogo,
                  color: claro ? AppColors.blanco : AppColors.moradoOscuro,
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _FranjaLogo(
                      color: claro
                          ? const Color(0xFF9C88D8)
                          : const Color(0xFFD9CCF5),
                      fondo: enPanel
                          ? (oscuro
                                ? AppColors.fondoOscuro
                                : AppColors.moradoOscuro)
                          : theme.cardTheme.color ?? theme.colorScheme.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Mantenimiento\nuniversitario',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: enPanel ? AppColors.blanco : null,
          ),
        ),
      ],
    );
  }

  Widget _formulario(
    ThemeData theme,
    bool oscuro, {
    required bool conEncabezado,
  }) {
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(8));
    final bordeGris = borde.copyWith(
      borderSide: BorderSide(
        color: oscuro ? AppColors.bordeOscuro : AppColors.gris,
      ),
    );

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (conEncabezado)
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: _encabezado(theme, oscuro),
              ),
            TextFormField(
              controller: _correo,
              enabled: !_enviando,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: 'Correo',
                border: borde,
                enabledBorder: bordeGris,
              ),
              validator: LoginPage.validarCorreo,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_enviando,
              obscureText: _ocultarPassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _enviar(),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                border: borde,
                enabledBorder: bordeGris,
                suffixIcon: IconButton(
                  tooltip: _ocultarPassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  icon: Icon(
                    _ocultarPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _ocultarPassword = !_ocultarPassword),
                ),
              ),
              validator: LoginPage.validarPassword,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.error_outline, color: theme.colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _enviando ? null : _enviar,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: oscuro ? null : AppColors.moradoOscuro,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Entrar'),
            ),
          ],
        ),
      ),
    );
  }
}

// Círculo con el ícono que sobresale arriba de la tarjeta
class _Avatar extends StatelessWidget {
  const _Avatar({required this.oscuro});

  final bool oscuro;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: oscuro ? AppColors.morado : AppColors.texto,
        shape: BoxShape.circle,
        border: Border.all(
          color: oscuro ? AppColors.superficieOscura : AppColors.lilaClaro,
          width: 4,
        ),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
      ),
      child: const Icon(
        Icons.manage_accounts,
        size: 48,
        color: AppColors.blanco,
      ),
    );
  }
}

class _FranjaLogo extends CustomPainter {
  const _FranjaLogo({required this.color, required this.fondo});

  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    // Medidas en pixeles de la imagen original (588 x 768)
    canvas.scale(size.height / 768);
    canvas.translate(0, 551);

    final linea = Path()
      ..moveTo(90, 11)
      ..lineTo(90, 112)
      ..quadraticBezierTo(90, 150, 128, 150)
      ..lineTo(170, 150);
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(
      linea,
      pincel
        ..color = fondo
        ..strokeWidth = 34,
    );
    canvas.drawPath(
      linea,
      pincel
        ..color = color
        ..strokeWidth = 22,
    );
  }

  @override
  bool shouldRepaint(_FranjaLogo anterior) =>
      anterior.color != color || anterior.fondo != fondo;
}

// Fondo de formas encimadas
class _FondoFranjas extends CustomPainter {
  const _FondoFranjas({required this.oscuro});

  final bool oscuro;

  Color get _medio =>
      oscuro ? const Color(0xFF2E2545) : const Color(0xFF7B62C4);
  Color get _lila => oscuro ? const Color(0xFF3B3A41) : const Color(0xFFCBBDEB);
  Color get _amarillo =>
      oscuro ? const Color(0xFFC9A23F) : const Color(0xFFE9B949);
  Color get _crema =>
      oscuro ? const Color(0xFF55545C) : const Color(0xFFF8E2A6);

  // Cada forma con su color y sus esquinas en proporción (0 a 1) a un
  // recuadro con la forma de la imagen de referencia. Se pintan en orden,
  // cada una encima de la anterior
  List<(Color, List<Offset>)> get _arriba => [
    (
      _medio,
      const [
        Offset(0.65, 0),
        Offset(0.81, 0),
        Offset(0, 0.56),
        Offset(0, 0.46),
      ],
    ),
    (
      _lila,
      const [
        Offset(0.39, 0),
        Offset(0.66, 0),
        Offset(0, 0.47),
        Offset(0, 0.45),
      ],
    ),
    (_amarillo, const [Offset(0, 0.29), Offset(0.3, 0.1), Offset(0, 0.45)]),
  ];

  List<(Color, List<Offset>)> get _abajo => [
    (_medio, const [Offset(1, 0.54), Offset(0.42, 1), Offset(0.17, 1)]),
    (_lila, const [Offset(1, 0.54), Offset(1, 1), Offset(0.42, 1)]),
    // Lo amarillo va pegado a lo morado, encima de lo lila
    (_amarillo, const [Offset(0.85, 0.81), Offset(0.63, 1), Offset(0.26, 1)]),
    (_crema, const [Offset(1, 0.7), Offset(1, 1), Offset(0.63, 1)]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = oscuro ? AppColors.fondoOscuro : AppColors.moradoOscuro,
    );

    final escala = min(size.width / 495, size.height / 725);
    final caja = Size(495 * escala, 725 * escala);
    final esquinaAbajo = Offset(
      size.width - caja.width,
      size.height - caja.height,
    );

    for (final (color, esquinas) in _arriba) {
      _pintar(canvas, _poligono(esquinas, Offset.zero, caja), color);
    }
    for (final (color, esquinas) in _abajo) {
      _pintar(canvas, _poligono(esquinas, esquinaAbajo, caja), color);
    }
  }

  Path _poligono(List<Offset> esquinas, Offset inicio, Size caja) {
    return Path()..addPolygon([
      for (final e in esquinas)
        inicio + Offset(e.dx * caja.width, e.dy * caja.height),
    ], true);
  }

  void _pintar(Canvas canvas, Path franja, Color color) {
    // Sombra más marcada para que se vean como hojas encimadas
    canvas.drawShadow(franja, Colors.black, 16, false);
    canvas.drawPath(franja, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FondoFranjas anterior) => anterior.oscuro != oscuro;
}
