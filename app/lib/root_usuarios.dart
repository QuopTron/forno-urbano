import 'package:flutter/material.dart';
import 'root_modelos.dart';
import 'theme.dart';
import 'widgets.dart';

/// Lista de cuentas de la plataforma con su estado activo.
class RootUsuarios extends StatelessWidget {
  final List<UsuarioRoot> usuarios;
  final Future<void> Function(UsuarioRoot, bool) onCambio;
  const RootUsuarios({
    super.key,
    required this.usuarios,
    required this.onCambio,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        const Text(
          'Activa o desactiva cuentas del negocio. La cuenta root no se puede cambiar.',
          style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
        ),
        const SizedBox(height: 4),
        for (final u in usuarios)
          _FilaUsuario(usuario: u, onCambio: (activo) => onCambio(u, activo)),
      ],
    );
  }
}

/// Una cuenta con nombre, rol y botón para activarla o desactivarla.
class _FilaUsuario extends StatefulWidget {
  final UsuarioRoot usuario;
  final Future<void> Function(bool) onCambio;
  const _FilaUsuario({required this.usuario, required this.onCambio});

  @override
  State<_FilaUsuario> createState() => _FilaUsuarioState();
}

class _FilaUsuarioState extends State<_FilaUsuario> {
  bool _ocupado = false;

  Future<void> _cambiar(bool activo) async {
    if (!activo) {
      final ok = await confirmDialog(
        context,
        title: '¿Desactivar esta cuenta?',
        message:
            '${widget.usuario.nombre} no podrá iniciar sesión hasta que la actives otra vez.',
        confirmLabel: 'Desactivar',
        icon: Icons.person_off_rounded,
      );
      if (ok != true) return;
    }
    setState(() => _ocupado = true);
    await widget.onCambio(activo);
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.usuario;
    final rol = switch (u.rol) {
      'cliente' => 'Cliente',
      'dueno' => 'Dueño',
      'empleado' => 'Empleado',
      'motociclista' => 'Motociclista',
      'root' => 'Root',
      _ => u.rol,
    };
    final detalle = [
      '@${u.usuario} · $rol',
      if ((u.email ?? '').isNotEmpty) u.email!,
      if ((u.telefono ?? '').isNotEmpty) u.telefono!,
      if (!u.activo) 'Inactiva',
    ].join(' · ');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.nombre,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 1),
                    Text(detalle,
                        style: const TextStyle(
                            color: Brand.textoSuave, fontSize: 12)),
                  ],
                ),
              ),
              Switch(
                value: u.activo,
                onChanged: u.esRoot || _ocupado ? null : _cambiar,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}
