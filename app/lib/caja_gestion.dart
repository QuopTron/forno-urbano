import 'package:flutter/material.dart';
import 'abrir_caja_dialog.dart';
import 'api.dart';
import 'caja_modelos.dart';
import 'cerrar_caja_dialog.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Caja del turno: abrir, cerrar con arqueo e historial de cierres.
class CajaGestionVista extends StatefulWidget {
  final String token;
  final EstadoCaja estado;
  final Future<void> Function() alCambiar;
  const CajaGestionVista({
    super.key,
    required this.token,
    required this.estado,
    required this.alCambiar,
  });

  @override
  State<CajaGestionVista> createState() => _CajaGestionVistaState();
}

class _CajaGestionVistaState extends State<CajaGestionVista> {
  bool _ocupado = false;

  Future<void> _abrir() async {
    final monto = await showDialog<int>(
      context: context,
      builder: (_) => const AbrirCajaDialogo(),
    );
    if (monto == null) return;
    setState(() => _ocupado = true);
    try {
      await Api.adminAbrirCaja(widget.token, monto);
      await widget.alCambiar();
      if (mounted) showToast(context, 'Caja abierta.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _cerrar(int esperado) async {
    final res = await showDialog<({int contado, String nota})>(
      context: context,
      builder: (_) => CerrarCajaDialogo(esperado: esperado),
    );
    if (res == null) return;
    setState(() => _ocupado = true);
    try {
      final sesion =
          await Api.adminCerrarCaja(widget.token, res.contado, res.nota);
      await widget.alCambiar();
      if (mounted) {
        showToast(context, 'Caja cerrada. ${textoDiferencia(sesion.diferencia)}.');
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final caja = widget.estado.abierta;
    final esperado = caja == null ? 0 : caja.montoInicial + widget.estado.efectivoSesion;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (caja != null) ...[
          const TituloGestion('Caja abierta',
              ayuda: 'El efectivo esperado es el fondo inicial más lo cobrado en efectivo desde que abriste.'),
          FilaMetrica('Abierta', formatFechaHora(caja.abiertaEn)),
          FilaMetrica('Fondo inicial', formatBs(caja.montoInicial)),
          FilaMetrica(
              'Efectivo cobrado en la sesión', formatBs(widget.estado.efectivoSesion)),
          const Divider(height: 1),
          FilaMetrica('Efectivo esperado', formatBs(esperado), fuerte: true),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _ocupado ? null : () => _cerrar(esperado),
            icon: const Icon(Icons.lock_rounded),
            label: const Text('Cerrar caja y hacer arqueo'),
          ),
        ] else ...[
          const TituloGestion('Caja cerrada',
              ayuda: 'Abre la caja al empezar el turno para cuadrar el efectivo cobrado.'),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: _ocupado ? null : _abrir,
            icon: const Icon(Icons.lock_open_rounded),
            label: const Text('Abrir caja'),
          ),
        ],
        const TituloGestion('Arqueos', ayuda: 'Últimos cierres de caja.'),
        if (widget.estado.arqueos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Todavía no hay arqueos.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 13)),
          )
        else
          for (final a in widget.estado.arqueos) _FilaArqueo(a),
      ],
    );
  }
}

/// Un cierre de caja del historial: fecha, esperado, contado y diferencia.
class _FilaArqueo extends StatelessWidget {
  final SesionCaja a;
  const _FilaArqueo(this.a);

  @override
  Widget build(BuildContext context) {
    final nota = (a.nota ?? '').trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatFechaHora(a.cerradaEn ?? ''),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
          const SizedBox(height: 2),
          Text(
            'Esperado ${formatBs(a.montoEsperado ?? 0)} · '
            'Contado ${formatBs(a.montoContado ?? 0)} · '
            '${textoDiferencia(a.diferencia)}',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5),
          ),
          if (nota.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('Nota: $nota',
                  style: const TextStyle(color: Brand.textoSuave, fontSize: 12)),
            ),
          const Divider(height: 14),
        ],
      ),
    );
  }
}
