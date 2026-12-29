import 'package:flutter/material.dart';
import 'api.dart';
import 'seccion_negocio_partes.dart';
import 'sede.dart';
import 'utils.dart';

/// Lista pública de sedes activas (nombre, dirección, horario y mapa).
class SedesPublicas extends StatefulWidget {
  const SedesPublicas({super.key});

  @override
  State<SedesPublicas> createState() => _SedesPublicasState();
}

class _SedesPublicasState extends State<SedesPublicas> {
  List<Sede>? _sedes;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final lista = await Api.sedes();
      if (mounted) setState(() => _sedes = lista);
    } catch (_) {
      if (mounted) setState(() => _sedes = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = _sedes;
    if (lista == null || lista.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Text('NUESTRAS SEDES', style: etiquetaNegocio),
        const SizedBox(height: 8),
        for (final s in lista)
          DatoNegocio(
            icono: Icons.storefront_rounded,
            texto: [
              s.nombre,
              if (s.direccion.isNotEmpty) s.direccion,
              if (s.horario.isNotEmpty) 'Horario: ${s.horario}',
            ].join(' · '),
            onTap: s.direccion.isEmpty ? null : () => openMapa(s.direccion),
          ),
      ],
    );
  }
}
