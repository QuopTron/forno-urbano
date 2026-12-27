import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'mapa_ubicacion.dart';
import 'theme.dart';
import 'ubicacion.dart';
import 'widgets.dart';

/// Formulario para crear o editar una ubicación del cliente.
/// El punto se elige tocando el mapa (OpenStreetMap) centrado en Sucre.
class UbicacionEditor extends StatefulWidget {
  final Ubicacion? ubicacion;
  const UbicacionEditor({super.key, this.ubicacion});

  @override
  State<UbicacionEditor> createState() => _UbicacionEditorState();
}

class _UbicacionEditorState extends State<UbicacionEditor> {
  late final TextEditingController _nombre;
  late final TextEditingController _direccion;
  late String _etiqueta;
  double? _lat, _lng;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = widget.ubicacion;
    _nombre = TextEditingController(text: u?.nombre ?? '');
    _direccion = TextEditingController(text: u?.direccion ?? '');
    _etiqueta = u?.etiqueta ?? 'casa';
    _lat = u?.lat;
    _lng = u?.lng;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().isEmpty) {
      setState(() => _error = 'Escribe un nombre (ej. Mi casa).');
      return;
    }
    if (_lat == null || _lng == null) {
      setState(() => _error = 'Toca el mapa para marcar tu ubicación.');
      return;
    }
    setState(() { _guardando = true; _error = null; });
    final estado = AppScope.read(context);
    try {
      final u = widget.ubicacion;
      if (u == null) {
        await estado.crearUbicacion(
            etiqueta: _etiqueta, nombre: _nombre.text.trim(),
            direccion: _direccion.text.trim(), lat: _lat!, lng: _lng!);
      } else {
        await estado.actualizarUbicacion(u.id,
            etiqueta: _etiqueta, nombre: _nombre.text.trim(),
            direccion: _direccion.text.trim(), lat: _lat!, lng: _lng!);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar la ubicación.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final marcado = _lat != null && _lng != null;
    return ModalShell(
      title: widget.ubicacion == null ? 'Nueva ubicación' : 'Editar ubicación',
      icon: Icons.add_location_alt_rounded,
      iconColor: Brand.verdeOscuro,
      maxWidth: 520,
      footer: FilledButton.icon(
        onPressed: _guardando ? null : _guardar,
        icon: const Icon(Icons.save_rounded),
        label: Text(_guardando ? 'Guardando...' : 'Guardar ubicación'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Elige el tipo de lugar y toca el mapa para marcar el punto. El mapa está centrado en Sucre.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 13)),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'casa', label: Text('Casa'), icon: Icon(Icons.home_rounded, size: 16)),
              ButtonSegment(value: 'oficina', label: Text('Oficina'), icon: Icon(Icons.business_rounded, size: 16)),
              ButtonSegment(value: 'otro', label: Text('Otro'), icon: Icon(Icons.place_rounded, size: 16)),
            ],
            selected: {_etiqueta},
            onSelectionChanged: (s) => setState(() => _etiqueta = s.first),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre (ej. Mi casa)',
              prefixIcon: Icon(Icons.bookmark_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _direccion,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Dirección o referencia (opcional)',
              prefixIcon: Icon(Icons.signpost_rounded, color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 220,
              child: MapaUbicacion(
                lat: _lat,
                lng: _lng,
                onPunto: (p) => setState(() {
                  _lat = p.latitude; _lng = p.longitude; _error = null;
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
          if (_error != null) ...[const SizedBox(height: 10), ErrorBox(message: _error!)],
        ],
      ),
    );
  }
}
