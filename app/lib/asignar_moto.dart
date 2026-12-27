import 'package:flutter/material.dart';
import 'cocina_reglas.dart';
import 'models.dart';
import 'theme.dart';
import 'utils.dart';

/// Nombre legible del motociclista asignado a un pedido.
String motoNombre(
    int? id, List<({int id, String nombre, String telefono})> motos) {
  for (final m in motos) {
    if (m.id == id) return m.nombre;
  }
  return id == null ? '' : 'Moto #$id';
}

/// Selector de motociclista para un pedido de delivery en el panel.
/// El valor 0 del desplegable significa "sin motociclista".
class AsignarMoto extends StatelessWidget {
  final Pedido pedido;
  final List<({int id, String nombre, String telefono})> motos;
  final String moneda;
  final Future<void> Function(Pedido, int?) onCambiar;

  const AsignarMoto({
    super.key,
    required this.pedido,
    required this.motos,
    required this.moneda,
    required this.onCambiar,
  });

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final ids = motos.map((m) => m.id).toSet();
    final valor = p.motoId != null && ids.contains(p.motoId) ? p.motoId! : 0;
    final texto = p.motoId == null
        ? ''
        : [
            'Moto: ${motoNombre(p.motoId, motos)}',
            if (p.motoEstado.isNotEmpty) textoMotoEstado(p.motoEstado),
            if (p.motoPrecio != null)
              'Delivery ${formatBs(p.motoPrecio!, moneda)}',
          ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 220,
          child: DropdownButtonFormField<int>(
            key: ValueKey('moto-${p.codigo}-${p.motoId}'),
            initialValue: valor,
            isDense: true,
            decoration: const InputDecoration(
              labelText: 'Motociclista',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            style: const TextStyle(
                color: Brand.texto, fontSize: 13, fontWeight: FontWeight.w600),
            items: [
              const DropdownMenuItem<int>(
                value: 0,
                child: Text('Sin motociclista',
                    style: TextStyle(fontSize: 13, color: Brand.texto)),
              ),
              for (final m in motos)
                DropdownMenuItem<int>(
                  value: m.id,
                  child: Text(m.nombre,
                      style: const TextStyle(fontSize: 13, color: Brand.texto)),
                ),
            ],
            onChanged: (v) => onCambiar(p, v == null || v == 0 ? null : v),
          ),
        ),
        if (texto.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(texto,
                style: const TextStyle(color: Brand.textoSuave, fontSize: 12)),
          ),
      ],
    );
  }
}
