import 'package:flutter/material.dart';
import 'theme.dart';
import 'utils.dart';

/// Piezas compartidas de la pestaña Gestión: líneas finas, sin tarjetas.

/// Título de sección con ayuda opcional y línea fina debajo.
class TituloGestion extends StatelessWidget {
  final String titulo;
  final String? ayuda;
  const TituloGestion(this.titulo, {super.key, this.ayuda});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text(titulo,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        if (ayuda != null) ...[
          const SizedBox(height: 2),
          Text(ayuda!,
              style: const TextStyle(color: Brand.textoSuave, fontSize: 12)),
        ],
        const SizedBox(height: 8),
        const Divider(height: 1),
      ],
    );
  }
}

/// Fila de etiqueta a la izquierda y valor a la derecha.
class FilaMetrica extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool fuerte;
  final bool suave;
  const FilaMetrica(this.etiqueta, this.valor,
      {super.key, this.fuerte = false, this.suave = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: TextStyle(
                color: fuerte ? Brand.texto : Brand.textoSuave,
                fontSize: fuerte ? 14 : 13,
                fontWeight: fuerte ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            valor,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: suave ? Brand.textoSuave : Brand.texto,
              fontSize: fuerte ? 16 : 13.5,
              fontWeight: fuerte ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Texto corto para la diferencia de caja: cuadró, sobró o faltó.
String textoDiferencia(int? d) {
  if (d == null) return '';
  if (d == 0) return 'Cuadró exacto';
  return d > 0 ? 'Sobró ${formatBs(d)}' : 'Faltó ${formatBs(-d)}';
}

/// Fecha "AAAA-MM-DD" como "DD/MM/AAAA" para mostrar.
String fechaCorta(String iso) {
  final p = iso.split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
}

/// Fecha y hora "AAAA-MM-DD HH:MM:SS" como "DD/MM HH:MM" para mostrar.
String fechaHora(String iso) {
  final p = iso.split(' ');
  final f = p.isNotEmpty ? fechaCorta(p[0]) : '';
  final h = p.length > 1 ? p[1].split(':').take(2).join(':') : '';
  return h.isEmpty ? f : '$f $h';
}
