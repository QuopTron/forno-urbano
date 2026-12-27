import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Diálogo para reportar un error de la app: lo revisa el administrador
/// de la plataforma (root). Devuelve true si se envió.
class ReportarErrorDialogo extends StatefulWidget {
  final String pantalla;
  final String version;
  const ReportarErrorDialogo({
    super.key,
    this.pantalla = '',
    this.version = '',
  });

  @override
  State<ReportarErrorDialogo> createState() => _ReportarErrorDialogoState();
}

class _ReportarErrorDialogoState extends State<ReportarErrorDialogo> {
  final _mensaje = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final mensaje = _mensaje.text.trim();
    if (mensaje.length < 5) {
      setState(() => _error = 'Cuenta qué pasó con un poco más de detalle.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await Api.enviarReporte(token,
          mensaje: mensaje,
          pantalla: widget.pantalla,
          version: widget.version);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    return ModalShell(
      title: 'Reportar un error',
      icon: Icons.bug_report_outlined,
      maxWidth: 440,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cuéntanos qué no funcionó. El administrador de la plataforma lo revisa y puede dejarte una nota.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mensaje,
            autofocus: true,
            maxLines: 4,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: '¿Qué pasó?',
              hintText: 'Ej. Al pagar con QR no apareció el comprobante.',
              alignLabelWithHint: true,
            ),
          ),
          if (widget.pantalla.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Pantalla: ${widget.pantalla}',
                style: const TextStyle(color: Brand.textoSuave, fontSize: 12)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            ErrorBox(message: _error!),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _enviando ? null : _enviar,
            icon: const Icon(Icons.send_rounded),
            label: Text(_enviando ? 'Enviando...' : 'Enviar reporte'),
          ),
          if (estado.user != null) ...[
            const SizedBox(height: 8),
            Text(
              'Se envía como ${estado.user!.nombre} (${estado.user!.rol}).',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// Abre el diálogo de reporte y avisa cuando se envía.
Future<void> abrirReportarError(BuildContext context, String pantalla) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => ReportarErrorDialogo(pantalla: pantalla),
  );
  if (ok == true && context.mounted) {
    showToast(context, 'Reporte enviado. Gracias por avisar.');
  }
}
