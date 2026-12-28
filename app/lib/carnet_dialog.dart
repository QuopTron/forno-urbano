import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';

/// Muestra la foto del carnet que subió el dueño al registrar al motociclista.
/// Solo el dueño puede verla: la API lo comprueba.
Future<void> verCarnet(BuildContext context, String token, int id,
    String nombre) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CarnetDialog(token: token, id: id, nombre: nombre),
  );
}

class _CarnetDialog extends StatefulWidget {
  final String token;
  final int id;
  final String nombre;
  const _CarnetDialog({
    required this.token,
    required this.id,
    required this.nombre,
  });

  @override
  State<_CarnetDialog> createState() => _CarnetDialogState();
}

class _CarnetDialogState extends State<_CarnetDialog> {
  Uint8List? _foto;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final bytes = await Api.adminCarnet(widget.token, widget.id);
      if (mounted) setState(() => _foto = bytes);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cargar el carnet.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.badge_rounded, color: Brand.verdeOscuro),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Carnet de ${widget.nombre}',
                      style: Brand.titulo(20, alto: 1.1, color: Brand.texto),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Brand.rojo)),
                )
              else if (_foto == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Flexible(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: InteractiveViewer(
                      maxScale: 4,
                      child: Image.memory(_foto!, fit: BoxFit.contain),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
