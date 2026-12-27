import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'aditamento.dart';
import 'app_state.dart';
import 'models.dart';
import 'opcion_pildora.dart';
import 'theme.dart';
import 'utils.dart';
import 'visor_pizza.dart';

/// Paso de personalización de una pizza: porciones (entre el mínimo y el
/// máximo del negocio) con animación 3D y aditamentos activos. Devuelve true
/// si el cliente la agregó al carrito.
Future<bool> abrirPersonalizar(BuildContext context, Producto producto) async {
  final res = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black87,
    builder: (_) => DialogPersonalizar(producto: producto),
  );
  return res == true;
}

/// Ventana oscura (como la carta): modelo 3D, porciones y aditamentos.
class DialogPersonalizar extends StatefulWidget {
  final Producto producto;
  const DialogPersonalizar({super.key, required this.producto});

  @override
  State<DialogPersonalizar> createState() => _DialogPersonalizarState();
}

class _DialogPersonalizarState extends State<DialogPersonalizar> {
  int _porciones = 0; // 0 = entera; al elegir 6..8 se corta en 3D
  final Set<String> _elegidos = {};

  /// Agrega la pizza con lo elegido y cierra la ventana.
  void _agregar(AppState estado) {
    estado.agregarLinea(widget.producto.id,
        porciones: _porciones, aditamentos: _elegidos.toList());
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final negocio = estado.menu?.negocio;
    final p = widget.producto;
    final min = negocio?.porcionesMin ?? 6;
    final max = negocio?.porcionesMax ?? 8;
    final extras = negocio?.aditamentos ?? const <Aditamento>[];
    final moneda = negocio?.moneda ?? 'Bs';
    final precio = p.precio +
        extras.where((a) => _elegidos.contains(a.id)).fold<int>(0, (s, a) => s + a.precio);
    final pantalla = MediaQuery.sizeOf(context);
    const titulo = TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5);
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent, // deja ver el borde redondeado
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 470, maxHeight: pantalla.height - 36),
        child: Container(
          decoration: BoxDecoration(
            color: Brand.horno,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white24),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Nombre de la pizza y botón de cerrar.
                Row(children: [
                  Expanded(
                    child: Text(p.nombre,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70)),
                ]),
                // Modelo 3D: entero al abrir; se corta al elegir porciones.
                SizedBox(
                  height: math.min(pantalla.height * 0.34, 290),
                  child: VisorPizza(
                      producto: p, porciones: _porciones, aditamentos: _elegidos.toList()),
                ),
                const SizedBox(height: 6),
                const Text('¿En cuántas porciones la cortamos?', style: titulo),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var n = min; n <= max; n++)
                    OpcionPildora(
                      texto: '$n porciones',
                      activa: _porciones == n,
                      onTap: () => setState(() => _porciones = n),
                    ),
                ]),
                if (extras.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text('Aditamentos (opcional)', style: titulo),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final a in extras)
                      OpcionPildora(
                        texto: a.precio > 0
                            ? '${a.nombre} +${formatBs(a.precio, moneda)}'
                            : a.nombre,
                        activa: _elegidos.contains(a.id),
                        onTap: () => setState(() {
                          if (!_elegidos.add(a.id)) _elegidos.remove(a.id);
                        }),
                      ),
                  ]),
                ],
                const SizedBox(height: 14),
                if (_porciones == 0)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Elige las porciones para continuar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, fontSize: 12)),
                  ),
                FilledButton.icon(
                  onPressed: _porciones == 0 ? null : () => _agregar(estado),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Brand.carbon,
                    disabledBackgroundColor: Colors.white24, disabledForegroundColor: Colors.white60,
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(_porciones == 0
                      ? 'Agregar al carrito'
                      : 'Agregar al carrito · ${formatBs(precio, moneda)}'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
