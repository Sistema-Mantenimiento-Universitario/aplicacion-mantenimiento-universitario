import 'package:flutter/material.dart';

class LogoUaa extends StatelessWidget {
  const LogoUaa({super.key, required this.alto, this.color});

  final double alto;

  // Si no se indica, usa el color principal del tema
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_uaa.png',
      height: alto,
      color: color ?? Theme.of(context).colorScheme.primary,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Universidad Autónoma de Aguascalientes',
    );
  }
}