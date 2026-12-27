import 'package:flutter/material.dart';
import 'theme.dart';

/// Botón tipo píldora que se marca al elegirlo (porciones, aditamentos).
/// [oscuro] en true usa texto blanco sobre fondo oscuro.
class OpcionPildora extends StatelessWidget {
  final String texto;
  final bool activa;
  final bool oscuro;
  final VoidCallback onTap;
  const OpcionPildora({
    super.key,
    required this.texto,
    required this.activa,
    required this.onTap,
    this.oscuro = true,
  });

  @override
  Widget build(BuildContext context) {
    final fondo = oscuro ? Colors.white : Brand.carbon;
    final letra = oscuro ? Brand.carbon : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: activa ? fondo : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: activa
                ? fondo
                : (oscuro ? Colors.white38 : Brand.borde),
          ),
        ),
        child: Text(
          texto,
          style: TextStyle(
            color: activa ? letra : (oscuro ? Colors.white : Brand.texto),
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
