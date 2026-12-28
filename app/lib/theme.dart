import 'package:flutter/material.dart';

/// Paleta de la marca: los colores del logo (negro sobre blanco).
class Brand {
  static const rojo = Color(0xFF141414);
  static const rojoOscuro = Color(0xFF000000);
  static const amarillo = Color(0xFF4A4A4A);
  static const crema = Color(0xFFFFFFFF);
  static const crema2 = Color(0xFFF2F2F2);
  static const carbon = Color(0xFF111111);
  static const verde = Color(0xFF2B2B2B);
  static const verdeOscuro = Color(0xFF444444);
  static const azul = Color(0xFF4F4F4F);
  static const naranja = Color(0xFF6E6E6E);
  static const morado = Color(0xFF303030);
  static const texto = Color(0xFF111111);
  static const textoSuave = Color(0xFF666666);
  static const borde = Color(0xFFE2E2E2);
  static const mostaza = Color(0xFFB3B3B3);
  static const mostazaOscuro = Color(0xFF111111);
  static const mostazaSuave = Color(0xFFF1F1F1);

  // Fondo del horno (solo decoración del inicio y el pie), en blanco y negro.
  static const horno = Color(0xFF111111);
  static const horno2 = Color(0xFF1A1A1A);

  // Tipografía de la marca: serif cálida para títulos, sans limpia para texto.
  static const serif = 'Fraunces';
  static const sans = 'Karla';

  /// Título con la serif de la marca.
  static TextStyle titulo(
    double tam, {
    Color color = Colors.white,
    FontWeight peso = FontWeight.w600,
    double alto = 1.08,
    double? espaciado,
    FontStyle estilo = FontStyle.normal,
  }) =>
      TextStyle(
        fontFamily: serif,
        fontSize: tam,
        fontWeight: peso,
        color: color,
        height: alto,
        letterSpacing: espaciado,
        fontStyle: estilo,
      );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.rojo,
    primary: Brand.rojo,
    secondary: Brand.amarillo,
    surface: Brand.crema,
    brightness: Brightness.light,
  ).copyWith(
    secondaryContainer: const Color(0xFFEDEDED),
    onSecondaryContainer: Brand.texto,
    tertiary: Brand.amarillo,
    tertiaryContainer: const Color(0xFFE5E5E5),
    onTertiaryContainer: Brand.texto,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.crema,
    visualDensity: VisualDensity.standard,
    fontFamily: Brand.sans,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: Brand.texto),
      bodySmall: TextStyle(color: Brand.textoSuave),
      bodyLarge: TextStyle(color: Brand.texto),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x22000000),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Brand.borde),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        side: const BorderSide(color: Brand.rojo, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Brand.borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Brand.borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Brand.rojo, width: 2),
      ),
      labelStyle: const TextStyle(color: Brand.textoSuave),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Brand.rojo, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Brand.crema,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.carbon,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: const BorderSide(color: Brand.borde),
    ),
    dividerTheme: const DividerThemeData(color: Brand.borde),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: Brand.rojo),
  );
}

/// Icono de marca: icono de Material con color y fondo suave.
class BrandIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double padding;
  final bool filled;

  const BrandIcon(
    this.icon, {
    super.key,
    this.color = Brand.rojo,
    this.size = 22,
    this.padding = 8,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final inner = Icon(icon, color: filled ? Colors.white : color, size: size);
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: inner,
    );
  }
}

/// Etiqueta de estado con color.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const StatusBadge(
      {super.key, required this.label, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

Color estadoColor(String estado) {
  switch (estado) {
    case 'esperando_pago':
      return Brand.naranja;
    case 'pago_en_revision':
      return Brand.azul;
    case 'por_confirmar':
      return Brand.azul;
    case 'confirmado':
      return Brand.morado;
    case 'en_preparacion':
      return Brand.amarillo;
    case 'en_camino':
      return Brand.azul;
    case 'listo_recojo':
      return Brand.verdeOscuro;
    case 'entregado':
      return Brand.verdeOscuro;
    case 'cancelado':
      return Brand.rojo;
    default:
      return Brand.textoSuave;
  }
}

IconData estadoIcon(String estado) {
  switch (estado) {
    case 'esperando_pago':
      return Icons.qr_code_2_rounded;
    case 'pago_en_revision':
      return Icons.fact_check_rounded;
    case 'por_confirmar':
      return Icons.pending_actions_rounded;
    case 'confirmado':
      return Icons.verified_rounded;
    case 'en_preparacion':
      return Icons.local_fire_department_rounded;
    case 'en_camino':
      return Icons.delivery_dining_rounded;
    case 'listo_recojo':
      return Icons.storefront_rounded;
    case 'entregado':
      return Icons.check_circle_rounded;
    case 'cancelado':
      return Icons.cancel_rounded;
    default:
      return Icons.info_rounded;
  }
}

Color pagoColor(String estado) {
  switch (estado) {
    case 'pendiente':
      return Brand.naranja;
    case 'en_revision':
      return Brand.azul;
    case 'confirmado':
      return Brand.verdeOscuro;
    case 'rechazado':
      return Brand.rojo;
    default:
      return Brand.textoSuave;
  }
}
