import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'theme.dart';

/// Línea de dato secundario del pedido en cocina.
class DatoCocina extends StatelessWidget {
  final String texto;
  final bool cursiva;
  const DatoCocina({super.key, required this.texto, this.cursiva = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: TextStyle(
        color: cursiva ? Brand.texto : Brand.textoSuave,
        fontSize: 12.5,
        fontStyle: cursiva ? FontStyle.italic : FontStyle.normal,
      ),
    );
  }
}

/// Botones de cocina según el grupo del pedido y los permisos del usuario.
class AccionesCocina extends StatelessWidget {
  final Pedido pedido;
  final String grupo;
  final Future<void> Function(Pedido) onAceptar;
  final Future<void> Function(Pedido, String) onEstado;

  const AccionesCocina({
    super.key,
    required this.pedido,
    required this.grupo,
    required this.onAceptar,
    required this.onEstado,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = pedido;
    final estilo = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
    );
    if (grupo == 'por_aceptar') {
      if (!state.can('pagos.confirmar')) {
        return const Text('Falta que se confirme el pago.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 12.5));
      }
      return Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => onAceptar(p),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(p.esEfectivo ? 'Aceptar pedido' : 'Aceptar pago'),
          style: estilo,
        ),
      );
    }
    if (!state.can('pedidos.gestionar')) return const SizedBox.shrink();
    if (grupo == 'por_preparar') {
      return Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => onEstado(p, 'en_preparacion'),
          icon: const Icon(Icons.local_fire_department_rounded, size: 18),
          label: const Text('Empezar a preparar'),
          style: estilo,
        ),
      );
    }
    if (grupo == 'en_horno' && p.metodo == 'recojo') {
      return Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => onEstado(p, 'listo_recojo'),
          icon: const Icon(Icons.storefront_rounded, size: 18),
          label: const Text('Listo para recojo'),
          style: estilo,
        ),
      );
    }
    if (grupo == 'en_horno' && p.metodo == 'delivery') {
      return const Text(
        'Marca cada pizza al sacarla; el motociclista avisa cuando sale.',
        style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
      );
    }
    return const SizedBox.shrink();
  }
}
