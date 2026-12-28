import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:url_launcher/url_launcher.dart';

/// Abre WhatsApp con un mensaje (en web abre en otra pestaña).
Future<void> openWhatsapp(String numero, String mensaje) async {
  final uri = Uri.parse(
      'https://wa.me/$numero?text=${Uri.encodeComponent(mensaje)}');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Página de Facebook del negocio.
const facebookForno =
    'https://www.facebook.com/p/Forno-Urbano-61591354356477/';

/// Abre la página de Facebook en otra pestaña.
Future<void> openFacebook([String url = facebookForno]) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// Muestra el WhatsApp con el código de Bolivia (+591) para leerlo fácil.
String whatsappBonito(String visible) {
  final limpio = visible.replaceAll(RegExp(r'[^0-9]'), '');
  if (limpio.isEmpty) return visible;
  if (limpio.startsWith('591')) return '+$limpio';
  if (limpio.length == 8) return '+591 $limpio';
  return visible;
}

Future<void> openMapa(String direccion) async {
  final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(direccion)}');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Elige una imagen, la comprime a JPG (máx 1280 px) y la devuelve como data URL.
/// Devuelve null si el usuario cancela. Lanza excepción con mensaje si falla.
Future<String?> pickImageDataUrl({int maxWidth = 1280, int quality = 82}) async {
  final files = await FilePicker.pickFiles(type: FileType.image);
  if (files.isEmpty) return null;
  final bytes = await files.first.readAsBytes();
  if (bytes.isEmpty) {
    throw Exception('No se pudo leer la imagen.');
  }
  Uint8List out = bytes;
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded != null) {
      var image = decoded;
      if (image.width > maxWidth) {
        image = img.copyResize(image, width: maxWidth,
            interpolation: img.Interpolation.linear);
      }
      if (image.width > 1600 || image.height > 1600) {
        image = img.copyResize(image, width: maxWidth,
            interpolation: img.Interpolation.linear);
      }
      out = Uint8List.fromList(img.encodeJpg(image, quality: quality));
    }
  } catch (_) {
    // Si no se puede decodificar (formato raro), se envía el original.
  }
  if (out.length > 2500000) {
    throw Exception('La imagen es muy pesada. Usa una foto más liviana.');
  }
  return 'data:image/jpeg;base64,${base64Encode(out)}';
}

String formatBs(num v, [String moneda = 'Bs']) => '$moneda ${v.toInt()}';

DateTime? _parseUtc(String s) {
  if (s.isEmpty) return null;
  final iso = s.contains('T') ? s : s.replaceFirst(' ', 'T');
  return DateTime.tryParse('${iso}Z')?.toLocal();
}

String formatHora(String s) {
  final d = _parseUtc(s);
  if (d == null) return '';
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

String formatFechaHora(String s) {
  final d = _parseUtc(s);
  if (d == null) return '';
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final hh = d.hour.toString().padLeft(2, '0');
  final mi = d.minute.toString().padLeft(2, '0');
  return '$dd/$mm $hh:$mi';
}

/// Abierto jueves a domingo desde las 18:30 (hora de Bolivia, UTC-4).
bool isOpenNow() {
  final bolivia = DateTime.now().toUtc().subtract(const Duration(hours: 4));
  final dia = bolivia.weekday; // 1=lunes ... 7=domingo
  final abiertoDia = dia >= DateTime.thursday && dia <= DateTime.sunday;
  final minutos = bolivia.hour * 60 + bolivia.minute;
  return abiertoDia && minutos >= 18 * 60 + 30;
}

/// Ejecuta una acción async mostrando errores como SnackBar.
Future<T?> runGuarded<T>(
  BuildContext context,
  Future<T> Function() action, {
  String? okMessage,
}) async {
  try {
    final res = await action();
    if (okMessage != null && context.mounted) showToast(context, okMessage);
    return res;
  } catch (e) {
    if (context.mounted) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      showToast(context, msg.isEmpty ? 'Ocurrió un error.' : msg, error: true);
    }
    return null;
  }
}

void showToast(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: error ? const Color(0xFF000000) : const Color(0xFF222222),
      duration: const Duration(seconds: 3),
      content: Row(
        children: [
          Icon(
            error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ));
}

class CancelToken {
  bool cancelled = false;
  void cancel() => cancelled = true;
}

/// Timer seguro: cancela al cerrar.
class SafeTimer {
  Timer? _timer;
  SafeTimer(Duration period, void Function() fn, {bool immediate = false}) {
    if (immediate) fn();
    _timer = Timer.periodic(period, (_) => fn());
  }
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
