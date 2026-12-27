import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cocina_reglas.dart';
import 'models.dart';
import 'temporizadores_cocina.dart';
import 'theme.dart';

/// Línea del pedido en cocina: porciones, aditamentos, ingredientes y horno.
class CocinaItem extends StatelessWidget {
  final Pedido pedido;
  final PedidoItem item;
  final int linea;
  final bool enHorno;

  const CocinaItem({
    super.key,
    required this.pedido,
    required this.item,
    required this.linea,
    required this.enHorno,
  });

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final producto = estado.productById(item.id);
    final ingredientes = producto?.ingredientes.join(', ') ?? '';
    final t = CocinaTemporizadores.instancia;
    final clave = CocinaTemporizadores.clave(pedido.codigo, linea);
    final activo = t.deLinea(clave);
    final listo = t.tieneListo(clave);
    final minutos = estado.menu?.negocio.hornoMin ?? 4;
    final pizza = '${item.cantidad}x ${item.nombre}';
    final detalle = [
      if (item.detalle.isNotEmpty) item.detalle,
      if (ingredientes.isNotEmpty) 'Ingredientes: $ingredientes',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Brand.crema2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Brand.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(pizza,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: Brand.texto)),
          if (detalle.isNotEmpty)
            Text(detalle,
                style: const TextStyle(
                    color: Brand.textoSuave, fontSize: 12, height: 1.3)),
          if (enHorno) ...[
            const SizedBox(height: 6),
            if (activo != null)
              Row(
                children: [
                  Icon(Icons.local_fire_department_rounded,
                      size: 16,
                      color: activo.terminado ? Brand.rojo : Brand.textoSuave),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      activo.terminado
                          ? '¡Listo! Saca $pizza'
                          : 'Horno · ${formatoCuenta(activo.restante)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: activo.terminado ? Brand.rojo : Brand.texto,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => t.sacar(clave),
                    icon: const Icon(Icons.outbox_rounded, size: 16),
                    label: const Text('Sacar'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      textStyle: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                ],
              )
            else if (listo)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 16, color: Brand.verdeOscuro),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text('Lista para servir',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Brand.verdeOscuro)),
                  ),
                  TextButton(
                    onPressed: () => t.iniciar(
                        codigo: pedido.codigo,
                        pizza: pizza,
                        linea: linea,
                        minutos: minutos),
                    child: const Text('Meter otra vez',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => t.iniciar(
                      codigo: pedido.codigo,
                      pizza: pizza,
                      linea: linea,
                      minutos: minutos),
                  icon: const Icon(Icons.local_fire_department_rounded, size: 16),
                  label: Text('Meter al horno · $minutos min'),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
