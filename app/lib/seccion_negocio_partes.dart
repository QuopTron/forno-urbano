import 'package:flutter/material.dart';
import 'theme.dart';

/// Estilo común de los antetítulos en mayúsculas.
const etiquetaNegocio = TextStyle(
    fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2.2, color: Brand.textoSuave);

/// Título de la sección: línea, antetítulo y nombre grande.
class EncabezadoNegocio extends StatelessWidget {
  const EncabezadoNegocio({super.key});

  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.sizeOf(context).width >= 700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 22, height: 1, color: Brand.borde),
            const SizedBox(width: 8),
            const Text('EL HORNO', style: etiquetaNegocio),
          ],
        ),
        const SizedBox(height: 8),
        Text('Sobre nosotros',
            style: TextStyle(
                fontSize: grande ? 34 : 27,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
                color: Brand.texto)),
      ],
    );
  }
}

/// Bloque con etiqueta, línea fina y texto (misión o visión).
class BloqueNegocio extends StatelessWidget {
  final String etiqueta;
  final String texto;
  const BloqueNegocio({super.key, required this.etiqueta, required this.texto});

  @override
  Widget build(BuildContext context) {
    if (texto.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: etiquetaNegocio),
        const SizedBox(height: 8),
        Container(height: 1, color: Brand.borde),
        const SizedBox(height: 10),
        Text(texto,
            style: const TextStyle(fontSize: 15, height: 1.55, color: Brand.texto)),
      ],
    );
  }
}

/// Fila de contacto con icono; si tiene [onTap] abre el enlace.
class DatoNegocio extends StatelessWidget {
  final IconData icono;
  final String texto;
  final VoidCallback? onTap;
  const DatoNegocio({super.key, required this.icono, required this.texto, this.onTap});

  @override
  Widget build(BuildContext context) {
    final fila = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 17, color: Brand.textoSuave),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto,
                style: const TextStyle(fontSize: 14, height: 1.35, color: Brand.texto)),
          ),
        ],
      ),
    );
    if (onTap == null) return fila;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: fila,
    );
  }
}
