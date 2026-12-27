import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'opcion_pildora.dart';
import 'theme.dart';
import 'utils.dart';

/// Reglas del menú que define el dueño: rango de porciones para cortar una
/// pizza (mínimo 6, por defecto 6 a 8) y qué aditamentos ve el cliente.
/// Se guardan con el mismo PUT de los datos del negocio.
class ReglasMenu extends StatefulWidget {
  const ReglasMenu({super.key});

  @override
  State<ReglasMenu> createState() => _ReglasMenuState();
}

class _ReglasMenuState extends State<ReglasMenu> {
  int _min = 6;
  int _max = 8;
  Set<String> _activos = {};
  bool _cargado = false;
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final n = AppScope.read(context).menu?.negocio;
    _min = n?.porcionesMin ?? 6;
    _max = n?.porcionesMax ?? 8;
    _activos = {for (final a in n?.aditamentos ?? const []) a.id};
  }

  /// Manda las reglas a la API y recarga el menú público.
  Future<void> _guardar() async {
    final estado = AppScope.read(context);
    final token = estado.token;
    if (token == null) return;
    setState(() => _guardando = true);
    try {
      await Api.adminSaveNegocio(token, {
        'porciones_min': _min,
        'porciones_max': _max,
        'aditamentos_activos': _activos.toList()..sort(),
      });
      await estado.reloadPublic();
      if (mounted) showToast(context, 'Reglas del menú guardadas.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogo =
        AppScope.of(context).menu?.negocio.aditamentosCatalogo ?? const [];
    const titulo = TextStyle(fontWeight: FontWeight.w800, fontSize: 14);
    const chico = TextStyle(fontWeight: FontWeight.w700, fontSize: 13);
    const ayuda = TextStyle(color: Brand.textoSuave, fontSize: 12.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Divider(),
        const SizedBox(height: 12),
        const Text('Porciones y aditamentos', style: titulo),
        const SizedBox(height: 4),
        const Text(
          'Cuántas porciones puede pedir el cliente (nunca menos de 6) y qué aditamentos ve en la pizza.',
          style: ayuda,
        ),
        const SizedBox(height: 12),
        const Text('Mínimo de porciones', style: chico),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var n = 6; n <= 10; n++)
            OpcionPildora(
              oscuro: false,
              texto: '$n',
              activa: _min == n,
              onTap: () => setState(() {
                _min = n;
                if (_max < n) _max = n;
              }),
            ),
        ]),
        const SizedBox(height: 12),
        const Text('Máximo de porciones', style: chico),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var n = 6; n <= 12; n++)
            OpcionPildora(
              oscuro: false,
              texto: '$n',
              activa: _max == n,
              onTap: () => setState(() {
                _max = n;
                if (_min > n) _min = n;
              }),
            ),
        ]),
        const SizedBox(height: 14),
        const Text('Aditamentos disponibles', style: chico),
        const SizedBox(height: 4),
        const Text('El cliente solo ve los marcados. Los modelos 3D los carga la plataforma.',
            style: ayuda),
        for (final a in catalogo)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: _activos.contains(a.id),
            onChanged: (v) => setState(() {
              if (v == true) {
                _activos.add(a.id);
              } else {
                _activos.remove(a.id);
              }
            }),
            title: Text('${a.nombre} (+${a.precio})',
                style: const TextStyle(fontSize: 13.5)),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _guardando ? null : _guardar,
          icon: const Icon(Icons.save_rounded),
          label: Text(_guardando ? 'Guardando...' : 'Guardar reglas del menú'),
        ),
      ],
    );
  }
}
