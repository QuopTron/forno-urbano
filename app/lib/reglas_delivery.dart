import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'opcion_pildora.dart';
import 'theme.dart';
import 'utils.dart';

/// Reglas del precio de envío que define el dueño: precio fijo, promedio o
/// por km. Se guardan con el mismo PUT de los datos del negocio.
class ReglasDelivery extends StatefulWidget {
  const ReglasDelivery({super.key});

  @override
  State<ReglasDelivery> createState() => _ReglasDeliveryState();
}

class _ReglasDeliveryState extends State<ReglasDelivery> {
  String _modo = 'fijo';
  final _precio = TextEditingController();
  final _porKm = TextEditingController();
  bool _cargado = false;
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final n = AppScope.read(context).menu?.negocio;
    _modo = n?.deliveryModo ?? 'fijo';
    _precio.text = '${n?.deliveryPrecio ?? 0}';
    _porKm.text = '${n?.deliveryPorKm ?? 0}';
  }

  @override
  void dispose() {
    _precio.dispose();
    _porKm.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final estado = AppScope.read(context);
    final token = estado.token;
    if (token == null) return;
    final precio = int.tryParse(_precio.text.trim());
    final porKm = int.tryParse(_porKm.text.trim());
    if (precio == null || precio < 0 || precio > 200) {
      showToast(context, 'Escribe un precio de envío entre 0 y 200.', error: true);
      return;
    }
    if (porKm == null || porKm < 0 || porKm > 100) {
      showToast(context, 'Escribe una tarifa por km entre 0 y 100.', error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      await Api.adminSaveNegocio(token, {
        'delivery_modo': _modo,
        'delivery_precio': precio,
        'delivery_por_km': porKm,
      });
      await estado.reloadPublic();
      if (mounted) showToast(context, 'Precio de envío guardado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final moneda = AppScope.of(context).menu?.negocio.moneda ?? 'Bs';
    const titulo = TextStyle(fontWeight: FontWeight.w800, fontSize: 14);
    const ayuda = TextStyle(color: Brand.textoSuave, fontSize: 12.5);
    const modos = [
      (valor: 'fijo', texto: 'Precio fijo'),
      (valor: 'por_km', texto: 'Por km'),
      (valor: 'promedio', texto: 'Promedio'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Divider(),
        const SizedBox(height: 12),
        const Text('Precio de envío (delivery)', style: titulo),
        const SizedBox(height: 4),
        const Text(
          'Fijo: el mismo para todos. Por km: precio base + tarifa por km desde el local (usa el punto del mapa del cliente). Promedio: punto medio entre el precio fijo y el de por km.',
          style: ayuda,
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in modos)
            OpcionPildora(
              oscuro: false,
              texto: m.texto,
              activa: _modo == m.valor,
              onTap: () => setState(() => _modo = m.valor),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _precio,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _modo == 'fijo'
                    ? 'Precio fijo ($moneda)'
                    : 'Precio base ($moneda)',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _porKm,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Por km ($moneda)'),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _guardando ? null : _guardar,
          icon: const Icon(Icons.save_rounded),
          label: Text(_guardando ? 'Guardando...' : 'Guardar precio de envío'),
        ),
      ],
    );
  }
}
