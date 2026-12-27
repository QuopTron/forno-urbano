import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'theme.dart';
import 'utils.dart';

/// Reglas del dueño para la cocina y el motociclista: minutos en el horno
/// por pizza y si el motociclista puede poner su precio de delivery.
class ReglasMoto extends StatefulWidget {
  const ReglasMoto({super.key});

  @override
  State<ReglasMoto> createState() => _ReglasMotoState();
}

class _ReglasMotoState extends State<ReglasMoto> {
  final _horno = TextEditingController();
  bool _precioActivo = true;
  bool _cargado = false;
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final n = AppScope.read(context).menu?.negocio;
    _horno.text = '${n?.hornoMin ?? 4}';
    _precioActivo = n?.motoPrecioActivo ?? true;
  }

  @override
  void dispose() {
    _horno.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final estado = AppScope.read(context);
    final token = estado.token;
    if (token == null) return;
    final min = int.tryParse(_horno.text.trim());
    if (min == null || min < 1 || min > 20) {
      showToast(context, 'Escribe entre 1 y 20 minutos en el horno.',
          error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      await Api.adminSaveNegocio(token, {
        'horno_min': min,
        'moto_precio_activo': _precioActivo,
      });
      await estado.reloadPublic();
      if (mounted) showToast(context, 'Reglas de cocina y moto guardadas.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Divider(),
        const SizedBox(height: 12),
        const Text('Cocina y motociclista',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 4),
        const Text(
          'Minutos que cada pizza pasa en el horno: la cocina usa ese tiempo para sus temporizadores y la alarma.',
          style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _horno,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutos en el horno por pizza (1 a 20)',
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: Brand.rojo,
          title: const Text('Permitir precio de delivery del motociclista',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          subtitle: const Text(
            'Si está activo, el motociclista puede anotar cuánto cobra por llevar el pedido.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
          ),
          value: _precioActivo,
          onChanged: (v) => setState(() => _precioActivo = v),
        ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: _guardando ? null : _guardar,
          icon: const Icon(Icons.save_rounded),
          label: Text(_guardando ? 'Guardando...' : 'Guardar cocina y moto'),
        ),
      ],
    );
  }
}
