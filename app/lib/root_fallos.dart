import 'package:flutter/material.dart';
import 'piezas_gestion.dart';
import 'root_modelos.dart';
import 'theme.dart';
import 'utils.dart';

/// Muestra los fallos de la plataforma: pedidos problemáticos y errores
/// recientes del Worker.
class RootFallos extends StatelessWidget {
  final FallosRoot fallos;
  const RootFallos({super.key, required this.fallos});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pedidos con problemas',
            style: Brand.titulo(18, color: Brand.texto)),
        const SizedBox(height: 6),
        if (fallos.pedidos.isEmpty)
          const Text('Sin pedidos problemáticos.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 13))
        else
          ...fallos.pedidos.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p.codigo} · ${p.nombre}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text('${p.motivo} · ${fechaCorta(p.creadoEn)}',
                              style: const TextStyle(
                                  color: Brand.textoSuave, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(p.estado,
                        style: const TextStyle(
                            color: Brand.rojo, fontSize: 12)),
                  ],
                ),
              )),
        const SizedBox(height: 16),
        Text('Errores del Worker',
            style: Brand.titulo(18, color: Brand.texto)),
        const SizedBox(height: 6),
        if (fallos.errores.isEmpty)
          const Text('Sin errores recientes.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 13))
        else
          ...fallos.errores.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${e.metodo} ${e.ruta}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(e.mensaje,
                        style: const TextStyle(
                            color: Brand.textoSuave, fontSize: 12)),
                    Text(fechaCorta(e.creadoEn),
                        style: const TextStyle(
                            color: Brand.textoSuave, fontSize: 11)),
                  ],
                ),
              )),
      ],
    );
  }
}
