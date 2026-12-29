import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'sede.dart';
import 'sede_editor.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Pestaña del dueño para gestionar las sedes (una o más) con su ubicación
/// y horario.
class SedesGestion extends StatefulWidget {
  const SedesGestion({super.key});

  @override
  State<SedesGestion> createState() => _SedesGestionState();
}

class _SedesGestionState extends State<SedesGestion> {
  List<Sede>? _sedes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final lista = await Api.adminSedes(token);
      if (mounted) {
        setState(() {
          _sedes = lista;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _editor([Sede? sede]) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => SedeEditor(sede: sede),
    );
    if (ok == true) {
      await _cargar();
      if (mounted) {
        showToast(context, sede == null ? 'Sede creada.' : 'Sede actualizada.');
      }
    }
  }

  Future<void> _borrar(Sede s) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final ok = await confirmDialog(
      context,
      title: '¿Borrar sede?',
      message: 'Se quitará "${s.nombre}" de las sedes.',
      confirmLabel: 'Borrar',
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminBorrarSede(token, s.id);
      await _cargar();
      if (mounted) showToast(context, 'Sede borrada.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(message: _error!, onRetry: _cargar);
    final lista = _sedes;
    if (lista == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Sedes del local',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Brand.texto)),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Brand.verdeOscuro),
              onPressed: () => _editor(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva sede'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (lista.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('Todavía no hay sedes. Crea la primera.',
                style: TextStyle(color: Brand.textoSuave)),
          )
        else
          ...lista.map((s) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s.nombre}${s.activo ? '' : ' (inactiva)'}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          if (s.direccion.isNotEmpty)
                            Text(s.direccion,
                                style: const TextStyle(
                                    color: Brand.textoSuave, fontSize: 12)),
                          if (s.horario.isNotEmpty)
                            Text('Horario: ${s.horario}',
                                style: const TextStyle(
                                    color: Brand.textoSuave, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar sede',
                      onPressed: () => _editor(s),
                      icon: const Icon(Icons.edit_outlined,
                          size: 20, color: Brand.textoSuave),
                    ),
                    IconButton(
                      tooltip: 'Borrar sede',
                      onPressed: () => _borrar(s),
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 20, color: Brand.textoSuave),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}
