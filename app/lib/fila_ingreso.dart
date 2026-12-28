import 'package:flutter/material.dart';
import 'caja_modelos.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Una línea de ingreso: descripción, fecha, monto, corregir y borrar.
class FilaIngreso extends StatelessWidget {
  final Ingreso e;
  final VoidCallback onEditar, onBorrar;
  const FilaIngreso(this.e,
      {super.key, required this.onEditar, required this.onBorrar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.descripcion,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 1),
                Text(fechaCorta(e.fecha),
                    style: const TextStyle(
                        color: Brand.textoSuave, fontSize: 12)),
              ],
            ),
          ),
          Text(formatBs(e.monto),
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 13.5)),
          IconButton(
            tooltip: 'Corregir ingreso',
            onPressed: onEditar,
            icon: const Icon(Icons.edit_outlined,
                size: 20, color: Brand.textoSuave),
          ),
          IconButton(
            tooltip: 'Borrar ingreso',
            onPressed: onBorrar,
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: Brand.textoSuave),
          ),
        ],
      ),
    );
  }
}
