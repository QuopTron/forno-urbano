import 'package:flutter/material.dart';
import 'caja_modelos.dart';
import 'gestion_grupos.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Una línea de egreso: descripción, grupo, fecha, monto, corregir y borrar.
class FilaEgreso extends StatelessWidget {
  final Egreso e;
  final VoidCallback onEditar, onBorrar;
  const FilaEgreso(this.e,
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
                Text('${etiquetaGrupo(e.grupo)} · ${fechaCorta(e.fecha)}',
                    style: const TextStyle(
                        color: Brand.textoSuave, fontSize: 12)),
              ],
            ),
          ),
          Text(formatBs(e.monto),
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 13.5)),
          IconButton(
            tooltip: 'Corregir egreso',
            onPressed: onEditar,
            icon: const Icon(Icons.edit_outlined,
                size: 20, color: Brand.textoSuave),
          ),
          IconButton(
            tooltip: 'Borrar egreso',
            onPressed: onBorrar,
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: Brand.textoSuave),
          ),
        ],
      ),
    );
  }
}
