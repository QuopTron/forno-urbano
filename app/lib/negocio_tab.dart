import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'reglas_delivery.dart';
import 'reglas_menu.dart';
import 'reglas_moto.dart';
import 'theme.dart';
import 'utils.dart';

/// Campos del formulario: clave de la API, etiqueta y renglones visibles.
const _campos = <({String clave, String etiqueta, int lineas})>[
  (clave: 'direccion', etiqueta: 'Dirección', lineas: 1),
  (clave: 'horario', etiqueta: 'Horario', lineas: 1),
  (clave: 'whatsapp_visible', etiqueta: 'WhatsApp visible', lineas: 1),
  (clave: 'whatsapp', etiqueta: 'WhatsApp con código de país (ej. 591...)', lineas: 1),
  (clave: 'correo', etiqueta: 'Correo', lineas: 1),
  (clave: 'tiktok', etiqueta: 'TikTok', lineas: 1),
  (clave: 'historia', etiqueta: 'Historia', lineas: 3),
  (clave: 'mision', etiqueta: 'Misión', lineas: 2),
  (clave: 'vision', etiqueta: 'Visión', lineas: 2),
];

/// Pestaña del panel del dueño para editar los datos públicos del negocio.
/// Se guardan en la API y el menú público se recarga al terminar.
class NegocioTab extends StatefulWidget {
  const NegocioTab({super.key});

  @override
  State<NegocioTab> createState() => _NegocioTabState();
}

class _NegocioTabState extends State<NegocioTab> {
  final Map<String, TextEditingController> _controles = {};
  bool _cargado = false;
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final n = AppScope.read(context).menu?.negocio;
    final valores = <String, String>{
      'direccion': n?.direccion ?? '',
      'horario': n?.horario ?? '',
      'whatsapp_visible': n?.whatsappVisible ?? '',
      'whatsapp': n?.whatsapp ?? '',
      'correo': n?.correo ?? '',
      'tiktok': n?.tiktok ?? '',
      'historia': n?.historia ?? '',
      'mision': n?.mision ?? '',
      'vision': n?.vision ?? '',
    };
    for (final campo in _campos) {
      _controles[campo.clave] =
          TextEditingController(text: valores[campo.clave] ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _controles.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    final estado = AppScope.read(context);
    final token = estado.token;
    if (token == null) return;
    setState(() => _guardando = true);
    final datos = <String, dynamic>{
      for (final campo in _campos)
        campo.clave: _controles[campo.clave]!.text.trim(),
    };
    try {
      await Api.adminSaveNegocio(token, datos);
      await estado.reloadPublic();
      if (mounted) showToast(context, 'Datos del negocio guardados.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        const Text('Datos públicos del negocio',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 4),
        const Text(
          'Los ve cualquier visitante antes de iniciar sesión. Se muestran en la página pública.',
          style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
        ),
        const SizedBox(height: 12),
        for (final campo in _campos) ...[
          TextField(
            controller: _controles[campo.clave],
            minLines: campo.lineas,
            maxLines: campo.lineas == 1 ? 1 : campo.lineas + 2,
            textCapitalization: campo.lineas == 1
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            decoration: InputDecoration(labelText: campo.etiqueta),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton.icon(
          onPressed: _guardando ? null : _guardar,
          icon: const Icon(Icons.save_rounded),
          label: Text(_guardando ? 'Guardando...' : 'Guardar datos del negocio'),
        ),
        // Reglas de porciones y aditamentos (se guardan aparte).
        const ReglasMenu(),
        // Precio de envío del delivery (se guarda aparte).
        const ReglasDelivery(),
        // Minutos en el horno y precio de delivery del motociclista.
        const ReglasMoto(),
      ],
    );
  }
}
