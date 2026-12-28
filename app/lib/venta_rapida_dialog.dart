import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'models.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Venta rápida en el local: solo la carta, cobro y listo.
/// El pedido queda como recojo pagado y entregado, con el nombre de quien cobra.
class VentaRapidaDialog extends StatefulWidget {
  const VentaRapidaDialog({super.key});

  @override
  State<VentaRapidaDialog> createState() => _VentaRapidaDialogState();
}

class _VentaRapidaDialogState extends State<VentaRapidaDialog> {
  final Map<String, int> _cantidades = {};
  String _pago = 'efectivo';
  bool _cobrando = false;
  String? _error;
  Pedido? _cerrada;

  int get _total {
    final productos = AppScope.read(context).menu?.productos ?? const [];
    return productos.fold<int>(0, (s, p) => s + p.precio * (_cantidades[p.id] ?? 0));
  }

  void _sumar(String id, int delta) {
    setState(() {
      final n = (_cantidades[id] ?? 0) + delta;
      if (n <= 0) {
        _cantidades.remove(id);
      } else {
        _cantidades[id] = n.clamp(1, 50);
      }
    });
  }

  Future<void> _cobrar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    setState(() {
      _cobrando = true;
      _error = null;
    });
    try {
      final pedido = await Api.adminVentaRapida(
        token,
        items: _cantidades.entries
            .map((e) => {'id': e.key, 'cantidad': e.value})
            .toList(),
        pagoMetodo: _pago,
      );
      if (!mounted) return;
      setState(() {
        _cerrada = pedido;
        _cantidades.clear();
        _pago = 'efectivo';
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cobrar la venta.');
    } finally {
      if (mounted) setState(() => _cobrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final productos = estado.menu?.productos ?? const <Producto>[];
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final total = _total;
    return ModalShell(
      title: 'Venta rápida',
      icon: Icons.point_of_sale_rounded,
      iconColor: Brand.verdeOscuro,
      maxWidth: 560,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorBox(message: _error!),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: Text('Total · ${_cantidades.values.fold(0, (a, b) => a + b)} ítems',
                    style: const TextStyle(
                        color: Brand.textoSuave, fontWeight: FontWeight.w600)),
              ),
              Text(formatBs(total, moneda),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Brand.verdeOscuro)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final m in const [('efectivo', 'Efectivo'), ('qr', 'QR')])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _pago == m.$1
                            ? Brand.verdeOscuro.withValues(alpha: 0.10)
                            : Colors.white,
                        side: BorderSide(
                            color: _pago == m.$1
                                ? Brand.verdeOscuro
                                : Brand.borde),
                      ),
                      onPressed: () => setState(() => _pago = m.$1),
                      icon: Icon(
                          m.$1 == 'efectivo'
                              ? Icons.payments_rounded
                              : Icons.qr_code_2_rounded,
                          color: _pago == m.$1
                              ? Brand.verdeOscuro
                              : Brand.textoSuave),
                      label: Text(m.$2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Brand.verdeOscuro),
            onPressed: _cobrando || _cantidades.isEmpty ? null : _cobrar,
            icon: _cobrando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_circle_rounded),
            label: Text(_cobrando
                ? 'Cobrando...'
                : 'Cobrar · ${formatBs(total, moneda)}'),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_cerrada != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Brand.verdeOscuro.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: Brand.verdeOscuro.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_rounded,
                      color: Brand.verdeOscuro),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Venta ${_cerrada!.codigo} registrada · ${formatBs(_cerrada!.total, moneda)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: Brand.texto),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text('Toca un producto para sumarlo a la venta.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
          const SizedBox(height: 8),
          for (final p in productos)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _sumar(p.id, 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                          p.categoria == 'slice'
                              ? Icons.pie_chart_rounded
                              : Icons.local_pizza_rounded,
                          size: 18,
                          color: Brand.rojo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.nombre,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(formatBs(p.precio, moneda),
                          style: const TextStyle(
                              color: Brand.textoSuave, fontSize: 13)),
                      const SizedBox(width: 8),
                      QtyStepper(
                        value: _cantidades[p.id] ?? 0,
                        onMinus: () => _sumar(p.id, -1),
                        onPlus: () => _sumar(p.id, 1),
                        color: Brand.verdeOscuro,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
