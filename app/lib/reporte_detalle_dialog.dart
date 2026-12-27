import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'piezas_gestion.dart';
import 'root_modelos.dart';
import 'theme.dart';
import 'widgets.dart';

/// Detalle de un reporte: root lo marca en revisión o lo resuelve con una nota.
class ReporteDetalleDialogo extends StatefulWidget {
  final ReporteError reporte;
  const ReporteDetalleDialogo({super.key, required this.reporte});

  @override
  State<ReporteDetalleDialogo> createState() => _ReporteDetalleDialogoState();
}

class _ReporteDetalleDialogoState extends State<ReporteDetalleDialogo> {
  late final _nota = TextEditingController(text: widget.reporte.nota ?? '');
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _cambiar(String estado) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await Api.rootActualizarReporte(token, widget.reporte.id,
          estado: estado, nota: _nota.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _guardando = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reporte;
    final color = r.estado == 'resuelto'
        ? Brand.verdeOscuro
        : r.estado == 'revisando'
            ? Brand.amarillo
            : Brand.rojo;
    return ModalShell(
      title: 'Reporte #${r.id}',
      icon: Icons.bug_report_outlined,
      maxWidth: 480,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${r.autor} · ${r.rol}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              Text(etiquetaReporte(r.estado),
                  style: TextStyle(
                      color: color, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (r.pantalla.isNotEmpty) 'Pantalla: ${r.pantalla}',
              if (r.version.isNotEmpty) 'Versión: ${r.version}',
              'Enviado: ${fechaHora(r.creadoEn)}',
            ].join(' · '),
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Brand.crema2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Brand.borde),
            ),
            child: Text(r.mensaje, style: const TextStyle(fontSize: 14)),
          ),
          if (r.resueltoEn != null) ...[
            const SizedBox(height: 8),
            Text('Resuelto: ${fechaHora(r.resueltoEn!)}',
                style:
                    const TextStyle(color: Brand.textoSuave, fontSize: 12)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _nota,
            maxLines: 3,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nota para el equipo (opcional)',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            ErrorBox(message: _error!),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _guardando || r.estado == 'revisando'
                      ? null
                      : () => _cambiar('revisando'),
                  icon: const Icon(Icons.visibility_rounded),
                  label: const Text('Revisando'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _guardando || r.estado == 'resuelto'
                      ? null
                      : () => _cambiar('resuelto'),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Resolver'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
