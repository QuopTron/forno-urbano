import 'package:flutter/material.dart';
import 'cocina_reglas.dart';
import 'temporizadores_cocina.dart';
import 'theme.dart';

/// Avisos de cocina: alarma de pizzas terminadas y temporizadores activos.
/// Se actualiza solo cada segundo mientras haya algo en el horno.
class AlarmasCocina extends StatelessWidget {
  const AlarmasCocina({super.key});

  @override
  Widget build(BuildContext context) {
    // Escucha al controlador: el widget es const y debe refrescarse solo.
    return ListenableBuilder(
      listenable: CocinaTemporizadores.instancia,
      builder: (context, _) => _contenido(),
    );
  }

  Widget _contenido() {
    final t = CocinaTemporizadores.instancia;
    final alarmas = t.alarmas.toList();
    final activos = t.ordenados;
    if (alarmas.isEmpty && activos.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final k in alarmas) _FilaAlarma(clave: k),
        if (activos.isNotEmpty) ...[
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < activos.length; i++)
                  _ChipTemporizador(temporizador: activos[i], primero: i == 0),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Aviso rojo de una pizza lista para sacar del horno.
class _FilaAlarma extends StatelessWidget {
  final String clave;
  const _FilaAlarma({required this.clave});

  @override
  Widget build(BuildContext context) {
    final t = CocinaTemporizadores.instancia;
    final activo = t.deLinea(clave);
    final texto = activo == null
        ? '¡Sacar del horno!'
        : '¡Sacar del horno! ${activo.codigo} · ${activo.pizza}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Brand.rojo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_active_rounded,
              color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: () => t.sacar(clave),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Sacar'),
          ),
        ],
      ),
    );
  }
}

/// Ficha corta de un temporizador; la primera es la que sale antes.
class _ChipTemporizador extends StatelessWidget {
  final TemporizadorCocina temporizador;
  final bool primero;
  const _ChipTemporizador({required this.temporizador, required this.primero});

  @override
  Widget build(BuildContext context) {
    final t = temporizador;
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: t.terminado ? Brand.rojo.withValues(alpha: 0.12) : Brand.crema2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Brand.borde),
      ),
      child: Row(
        children: [
          Icon(
            primero ? Icons.local_fire_department_rounded : Icons.timer_rounded,
            size: 15,
            color: primero ? Brand.rojo : Brand.textoSuave,
          ),
          const SizedBox(width: 4),
          Text(
            '${primero ? 'Sale primero · ' : ''}${t.codigo} · ${t.pizza} · '
            '${formatoCuenta(t.restante)}',
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: Brand.texto),
          ),
        ],
      ),
    );
  }
}
