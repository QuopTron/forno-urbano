import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';

/// Ventana modal con encabezado, cuerpo desplazable y tamaño adaptable (celular/PC).
class ModalShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;
  final Widget? footer;
  final double maxWidth;
  final VoidCallback? onClose;

  const ModalShell({
    super.key,
    required this.title,
    required this.icon,
    this.iconColor = Brand.rojo,
    required this.child,
    this.footer,
    this.maxWidth = 520,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      backgroundColor: Brand.crema,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: screen.height * 0.92,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BrandIcon(icon, color: iconColor, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Brand.texto,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded,
                        color: Brand.textoSuave),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: child,
                ),
              ),
              if (footer != null) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 12),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppDialog extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final bool dismissible;

  const AppDialog({
    super.key,
    required this.child,
    this.maxWidth = 520,
    this.dismissible = true,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return PopScope(
      canPop: dismissible,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        backgroundColor: Brand.crema,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: screen.height * 0.92,
          ),
          child: child,
        ),
      ),
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool danger = false,
  IconData icon = Icons.help_outline_rounded,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AppDialog(
      maxWidth: 420,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandIcon(icon,
                color: danger ? Brand.rojo : Brand.amarillo, size: 30, padding: 12),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: Brand.texto)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.textoSuave, fontSize: 14)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(cancelLabel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: danger ? Brand.rojo : Brand.rojo,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(confirmLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return res == true;
}

class LoadingBox extends StatelessWidget {
  final String label;
  const LoadingBox({super.key, this.label = 'Cargando...'});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(color: Brand.textoSuave)),
        ],
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorBox({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.rojo.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Brand.rojo.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Brand.rojo),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Brand.texto)),
          ),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final int value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final Color color;
  const QtyStepper({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.color = Brand.rojo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove_rounded, onMinus),
          SizedBox(
            width: 26,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: Brand.texto)),
          ),
          _btn(Icons.add_rounded, onPlus),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 19, color: color),
        ),
      );
}

/// Logo circular de la empresa (blanco y negro).
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: 'Logo de Forno Urbano',
          errorBuilder: (_, __, ___) => BrandIcon(
            Icons.local_pizza_rounded,
            color: Brand.rojo,
            size: size * 0.5,
            padding: size * 0.24,
            filled: true,
          ),
        ),
      ),
    );
  }
}

class ProductImage extends StatelessWidget {
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  const ProductImage(this.assetPath,
      {super.key, this.width, this.height, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (assetPath.isEmpty) return _fallback();
    if (assetPath.startsWith('http://') || assetPath.startsWith('https://')) {
      return Image.network(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    if (assetPath.startsWith('/')) {
      return Image.network(
        '$kApiBase$assetPath',
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() => Container(
        width: width,
        height: height,
        color: Brand.crema2,
        alignment: Alignment.center,
        child: const Icon(Icons.local_pizza_rounded,
            color: Brand.amarillo, size: 42),
      );
}

/// Muestra bytes de imagen (QR o comprobante) con zoom.
class BytesImage extends StatelessWidget {
  final Uint8List bytes;
  final double? height;
  const BytesImage(this.bytes, {super.key, this.height});

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      maxScale: 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.memory(
          bytes,
          height: height,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

/// Fila de datos con icono de color.
class InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String? value;
  const InfoRow({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        BrandIcon(icon, color: color, size: 18, padding: 7),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value == null ? label : '$label: $value',
            style: const TextStyle(color: Brand.texto, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
