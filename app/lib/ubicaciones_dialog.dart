import 'package:flutter/material.dart';
import 'app_state.dart';
import 'fila_ubicacion.dart';
import 'theme.dart';
import 'ubicacion.dart';
import 'ubicacion_editor.dart';
import 'utils.dart';
import 'widgets.dart';

/// Lista de ubicaciones guardadas del cliente (máximo 3: casa, oficina u otro).
/// Cada una se marca en el mapa de Sucre para usarla al pedir delivery.
class UbicacionesDialog extends StatefulWidget {
  const UbicacionesDialog({super.key});

  @override
  State<UbicacionesDialog> createState() => _UbicacionesDialogState();
}

class _UbicacionesDialogState extends State<UbicacionesDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recargar());
  }

  /// Vuelve a pedir las ubicaciones al servidor (silencioso si falla).
  Future<void> _recargar() async {
    try {
      await AppScope.read(context).cargarUbicaciones();
    } catch (_) {}
  }

  /// Abre el editor: sin ubicación crea una nueva; con ubicación la edita.
  Future<void> _abrirEditor([Ubicacion? ubicacion]) async {
    final guardo = await showDialog<bool>(
      context: context,
      builder: (_) => UbicacionEditor(ubicacion: ubicacion),
    );
    if (guardo == true && mounted) {
      showToast(context,
          ubicacion == null ? 'Ubicación guardada.' : 'Ubicación actualizada.');
    }
  }

  Future<void> _borrar(Ubicacion u) async {
    final estado = AppScope.read(context);
    final ok = await confirmDialog(
      context,
      title: '¿Borrar ubicación?',
      message: 'Se quitará "${u.nombre}" de tus ubicaciones guardadas.',
      confirmLabel: 'Borrar',
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    try {
      await estado.borrarUbicacion(u.id);
      if (mounted) showToast(context, 'Ubicación borrada.');
    } catch (e) {
      if (mounted) {
        showToast(context, e.toString().replaceFirst('Exception: ', ''),
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = AppScope.of(context).ubicaciones;
    return ModalShell(
      title: 'Mis ubicaciones',
      icon: Icons.location_on_rounded,
      iconColor: Brand.verdeOscuro,
      maxWidth: 520,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Guarda hasta 3 lugares (casa, oficina u otro) marcándolos en el mapa de Sucre. Los usas al pedir delivery.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'Todavía no tienes ubicaciones guardadas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.textoSuave),
              ),
            )
          else
            for (final u in lista)
              FilaUbicacion(
                ubicacion: u,
                onEditar: () => _abrirEditor(u),
                onBorrar: () => _borrar(u),
              ),
          const SizedBox(height: 6),
          if (lista.length < 3)
            FilledButton.icon(
              onPressed: () => _abrirEditor(),
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text('Agregar ubicación'),
            )
          else
            const Text(
              'Ya tienes el máximo de 3 ubicaciones.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
            ),
        ],
      ),
    );
  }
}
