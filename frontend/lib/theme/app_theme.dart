import 'package:flutter/material.dart';

/// Paleta de la aplicación
class AppColors {
  static const crema = Color(0xFFFEFCED);
  static const amarilloClaro = Color(0xFFFCF4DA);
  static const amarillo = Color(0xFFEFC84A);
  static const lilaSuave = Color(0xFFEBE5F8);
  static const lilaClaro = Color(0xFFDAD0F0);
  static const morado = Color(0xFF5F45A8);
  static const moradoOscuro = Color(0xFF4B348C);

  // Estados pendiente, finalizada y cancelada
  static const naranjaClaro = Color(0xFFFDE8D7);
  static const naranja = Color(0xFFF4A261);
  static const verdeClaro = Color(0xFFE2F3E6);
  static const verde = Color(0xFF8CCB9F);
  static const grisClaro = Color(0xFFF0F0F3);
  static const gris = Color(0xFFB8B8C2);

  /// Texto oscuro, como el de la referencia.
  static const texto = Color(0xFF2D2A3A);
  static const blanco = Colors.white;

  // Modo oscuro
  static const fondoOscuro = Color(0xFF18181C);
  static const superficieOscura = Color(0xFF222126);
  static const bordeOscuro = Color(0xFF3B3A41);
  static const moradoApagado = Color(0xFF5E5285);
}

/// Modo de tema actual. Empieza siguiendo al sistema operativo/navegador.
final ValueNotifier<ThemeMode> modoTema = ValueNotifier(ThemeMode.system);

/// Botón para alternar entre modo claro y oscuro.
class BotonTema extends StatelessWidget {
  const BotonTema({super.key});

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: oscuro ? 'Modo claro' : 'Modo oscuro',
      icon: Icon(oscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () =>
          modoTema.value = oscuro ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

class AppTheme {
  static ThemeData get claro {
    const esquema = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.morado,
      onPrimary: AppColors.blanco,
      primaryContainer: AppColors.lilaClaro,
      onPrimaryContainer: AppColors.texto,
      secondary: AppColors.amarillo,
      onSecondary: AppColors.texto,
      secondaryContainer: AppColors.amarilloClaro,
      onSecondaryContainer: AppColors.texto,
      tertiary: AppColors.lilaClaro,
      onTertiary: AppColors.texto,
      error: Color(0xFFB3261E),
      onError: AppColors.blanco,
      surface: AppColors.blanco,
      onSurface: AppColors.texto,
    );

    return ThemeData(
      colorScheme: esquema,
      scaffoldBackgroundColor: AppColors.blanco,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.blanco,
        foregroundColor: AppColors.texto,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.blanco,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.lilaClaro),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.lilaClaro,
        labelStyle: TextStyle(color: AppColors.texto),
        side: BorderSide.none,
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.morado),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.morado,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.morado,
        foregroundColor: AppColors.blanco,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.morado,
          foregroundColor: AppColors.blanco,
        ),
      ),
    );
  }

  static ThemeData get oscuro {
    const esquema = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.lilaClaro,
      onPrimary: AppColors.texto,
      primaryContainer: AppColors.morado,
      onPrimaryContainer: AppColors.blanco,
      secondary: AppColors.amarillo,
      onSecondary: AppColors.texto,
      secondaryContainer: Color(0xFF4A4100),
      onSecondaryContainer: AppColors.amarilloClaro,
      tertiary: AppColors.morado,
      onTertiary: AppColors.blanco,
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      surface: AppColors.fondoOscuro,
      onSurface: AppColors.crema,
    );

    return ThemeData(
      colorScheme: esquema,
      scaffoldBackgroundColor: AppColors.fondoOscuro,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.superficieOscura,
        foregroundColor: AppColors.amarillo,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.superficieOscura,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.bordeOscuro),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.morado,
        labelStyle: TextStyle(color: AppColors.blanco),
        iconTheme: IconThemeData(color: AppColors.blanco),
        side: BorderSide.none,
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.lilaClaro),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lilaClaro,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.morado,
        foregroundColor: AppColors.blanco,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.morado,
          foregroundColor: AppColors.blanco,
        ),
      ),
    );
  }
}
