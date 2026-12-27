import 'package:flutter/material.dart';
import 'opcion_pildora.dart';
import 'theme.dart';
import 'ubicacion.dart';

/// Opciones de recojo con anticipación: minutos de espera o lo antes posible.
const opcionesRecojo = <(String, int?)>[
  ('Lo antes posible', null),
  ('En 30 min', 30),
  ('En 1 hora', 60),
  ('En 2 horas', 120),
];

/// Dirección de delivery: el cliente elige una ubicación guardada o escribe
/// otra dirección. Llama a [onElegir] con null si elige "Otra dirección".
class SelectorEntrega extends StatelessWidget {
  final List<Ubicacion> ubicaciones;
  final int? ubicacionId; // null = otra dirección
  final TextEditingController direccion;
  final ValueChanged<Ubicacion?> onElegir;

  const SelectorEntrega({
    super.key,
    required this.ubicaciones,
    required this.ubicacionId,
    required this.direccion,
    required this.onElegir,
  });

  @override
  Widget build(BuildContext context) {
    Ubicacion? elegida;
    for (final u in ubicaciones) {
      if (u.id == ubicacionId) elegida = u;
    }
    final textoDireccion = elegida == null
        ? ''
        : (elegida.direccion.trim().isEmpty
            ? elegida.nombre
            : elegida.direccion.trim());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ubicaciones.isNotEmpty) ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final u in ubicaciones)
              OpcionPildora(
                oscuro: false,
                texto: '${u.nombre} · ${u.etiquetaVisible}',
                activa: ubicacionId == u.id,
                onTap: () => onElegir(u),
              ),
            OpcionPildora(
              oscuro: false,
              texto: 'Otra dirección',
              activa: ubicacionId == null,
              onTap: () => onElegir(null),
            ),
          ]),
          const SizedBox(height: 10),
        ],
        if (elegida != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Brand.crema,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.borde),
            ),
            child: Row(children: [
              const Icon(Icons.location_on_rounded, color: Brand.rojo, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(textoDireccion,
                        style: const TextStyle(
                            color: Brand.texto, fontWeight: FontWeight.w700)),
                    Text(
                      elegida.tienePunto
                          ? 'Punto marcado en el mapa.'
                          : 'Sin punto en el mapa: el envío usa el precio base.',
                      style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ]),
          )
        else
          TextFormField(
            controller: direccion,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Dirección de entrega',
              hintText: 'Calle, número, zona o referencia',
              prefixIcon: Icon(Icons.location_on_rounded, color: Brand.rojo),
            ),
            validator: (v) => (v == null || v.trim().length < 4)
                ? 'Escribe tu dirección para el delivery.'
                : null,
          ),
      ],
    );
  }
}

/// Chips para elegir cuándo recoger el pedido en el local.
class ChipsRecojo extends StatelessWidget {
  final int? seleccion;
  final ValueChanged<int?> onCambio;

  const ChipsRecojo({super.key, required this.seleccion, required this.onCambio});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final o in opcionesRecojo)
        OpcionPildora(
          oscuro: false,
          texto: o.$1,
          activa: seleccion == o.$2,
          onTap: () => onCambio(o.$2),
        ),
    ]);
  }
}
