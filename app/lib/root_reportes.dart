import 'package:flutter/material.dart';
import 'piezas_gestion.dart';
import 'reporte_detalle_dialog.dart';
import 'root_modelos.dart';
import 'theme.dart';

/// Abre el detalle de un reporte y recarga la lista si root lo cambia.
Future<void> abrirDetalleReporte(
  BuildContext context,
  ReporteError reporte,
  Future<void> Function() onCambio,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => ReporteDetalleDialogo(reporte: reporte),
  );
  if (ok == true) await onCambio();
}

/// Lista de reportes de errores para root, con filtro por estado.
class RootReportes extends StatelessWidget {
  final List<ReporteError> reportes;
  final String filtro;
  final ValueChanged<String> onFiltro;
  final Future<void> Function() onCambio;

  const RootReportes({
    super.key,
    required this.reportes,
    required this.filtro,
    required this.onFiltro,
    required this.onCambio,
  });

  static const filtros = ['', 'nuevo', 'revisando', 'resuelto'];
  String _etiq(String f) => f.isEmpty ? 'Todos' : etiquetaReporte(f);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final f in filtros)
              ChoiceChip(
                label: Text(_etiq(f)),
                selected: filtro == f,
                onSelected: (_) => onFiltro(f),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (reportes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'No hay reportes con este filtro.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.textoSuave),
            ),
          )
        else
          for (final r in reportes)
            _FilaReporte(reporte: r, onCambio: onCambio),
      ],
    );
  }
}

/// Una línea de reporte: mensaje, autor y estado.
class _FilaReporte extends StatelessWidget {
  final ReporteError reporte;
  final Future<void> Function() onCambio;
  const _FilaReporte({required this.reporte, required this.onCambio});

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    final color = r.estado == 'resuelto'
        ? Brand.verdeOscuro
        : r.estado == 'revisando'
            ? Brand.amarillo
            : Brand.rojo;
    final quien = [
      r.autor,
      r.rol,
      if (r.pantalla.isNotEmpty) r.pantalla,
    ].where((s) => s.isNotEmpty).join(' · ');
    return InkWell(
      onTap: () => abrirDetalleReporte(context, r, onCambio),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.bug_report_outlined, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.mensaje,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text('$quien · ${fechaHora(r.creadoEn)}',
                      style: const TextStyle(
                          color: Brand.textoSuave, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(etiquetaReporte(r.estado),
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
