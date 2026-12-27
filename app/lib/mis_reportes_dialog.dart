import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'piezas_gestion.dart';
import 'root_modelos.dart';
import 'theme.dart';
import 'widgets.dart';

/// "Mis reportes": el usuario ve sus errores enviados y la nota de root.
class MisReportesDialogo extends StatefulWidget {
  const MisReportesDialogo({super.key});

  @override
  State<MisReportesDialogo> createState() => _MisReportesDialogoState();
}

class _MisReportesDialogoState extends State<MisReportesDialogo> {
  List<ReporteError>? _reportes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Pide al servidor los reportes del usuario con sesión.
  Future<void> _cargar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final lista = await Api.misReportes(token);
      if (mounted) setState(() => _reportes = lista);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: 'Mis reportes',
      icon: Icons.bug_report_outlined,
      maxWidth: 460,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Aquí ves lo que enviaste. El administrador de la plataforma deja una nota cuando lo revisa.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            ErrorBox(message: _error!)
          else if (_reportes == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_reportes!.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Todavía no enviaste ningún reporte.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.textoSuave),
              ),
            )
          else
            for (final r in _reportes!) _FilaMiReporte(reporte: r),
        ],
      ),
    );
  }
}

/// Una línea: mensaje, fecha, estado y la nota de root si existe.
class _FilaMiReporte extends StatelessWidget {
  final ReporteError reporte;
  const _FilaMiReporte({required this.reporte});

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    final color = r.estado == 'resuelto'
        ? Brand.verdeOscuro
        : r.estado == 'revisando'
            ? Brand.amarillo
            : Brand.rojo;
    final nota = (r.nota ?? '').trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(r.mensaje, style: const TextStyle(fontSize: 13.5)),
              ),
              const SizedBox(width: 8),
              Text(etiquetaReporte(r.estado),
                  style: TextStyle(
                      color: color, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              fechaHora(r.creadoEn),
              if (r.resueltoEn != null) 'Resuelto: ${fechaHora(r.resueltoEn!)}',
            ].join(' · '),
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
          ),
          if (nota.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Brand.crema2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Brand.borde),
              ),
              child: Text('Respuesta: $nota',
                  style: const TextStyle(fontSize: 13)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Abre "Mis reportes".
Future<void> abrirMisReportes(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const MisReportesDialogo(),
    );
