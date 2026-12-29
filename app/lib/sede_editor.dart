import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'mapa_ubicacion.dart';
import 'sede.dart';
import 'theme.dart';
import 'widgets.dart';

/// Formulario para crear o editar una sede: nombre, dirección, horario,
/// punto en el mapa y si está activa.
class SedeEditor extends StatefulWidget {
  final Sede? sede;
  const SedeEditor({super.key, this.sede});

  @override
  State<SedeEditor> createState() => _SedeEditorState();
}

class _SedeEditorState extends State<SedeEditor> {
  late final TextEditingController _nombre;
  late final TextEditingController _direccion;
  late final TextEditingController _horario;
  double? _lat, _lng;
  late bool _activo;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.sede;
    _nombre = TextEditingController(text: s?.nombre ?? '');
    _direccion = TextEditingController(text: s?.direccion ?? '');
    _horario = TextEditingController(text: s?.horario ?? '');
    _lat = s?.lat;
    _lng = s?.lng;
    _activo = s?.activo ?? true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    _horario.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().length < 2) {
      setState(() => _error = 'Escribe el nombre de la sede.');
      return;
    }
    if (_lat == null || _lng == null) {
      setState(() => _error = 'Toca el mapa para marcar la sede.');
      return;
    }
    final token = AppScope.read(context).token;
    if (token == null) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final s = widget.sede;
      if (s == null) {
        await Api.adminCrearSede(token,
            nombre: _nombre.text.trim(),
            direccion: _direccion.text.trim(),
            horario: _horario.text.trim(),
            lat: _lat,
            lng: _lng,
            activo: _activo);
      } else {
        await Api.adminActualizarSede(token, s.id,
            nombre: _nombre.text.trim(),
            direccion: _direccion.text.trim(),
            horario: _horario.text.trim(),
            lat: _lat,
            lng: _lng,
            activo: _activo);
      }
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
    final marcado = _lat != null && _lng != null;
    return ModalShell(
      title: widget.sede == null ? 'Nueva sede' : 'Editar sede',
      icon: Icons.storefront_rounded,
      iconColor: Brand.verdeOscuro,
      maxWidth: 520,
      footer: FilledButton.icon(
        onPressed: _guardando ? null : _guardar,
        icon: const Icon(Icons.save_rounded),
        label: Text(_guardando ? 'Guardando...' : 'Guardar sede'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Agrega una sede con su dirección, horario y punto en el mapa.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre de la sede (ej. Sucursal Centro)',
              prefixIcon: Icon(Icons.storefront_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _direccion,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Dirección',
              prefixIcon: Icon(Icons.location_on_rounded,
                  color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _horario,
            decoration: const InputDecoration(
              labelText: 'Horario (ej. Lun-Sáb 18:00-23:00)',
              prefixIcon: Icon(Icons.schedule_rounded, color: Brand.azul),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 200,
              child: MapaUbicacion(
                lat: _lat,
                lng: _lng,
                onPunto: (p) => setState(() {
                  _lat = p.latitude;
                  _lng = p.longitude;
                  _error = null;
                }),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            marcado
                ? 'Punto: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}'
                : 'Sin punto marcado. Toca el mapa.',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sede activa',
                style: TextStyle(fontWeight: FontWeight.w700)),
            value: _activo,
            onChanged: (v) => setState(() => _activo = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            ErrorBox(message: _error!),
          ],
        ],
      ),
    );
  }
}
