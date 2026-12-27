import 'aditamento.dart';

/// Una línea del carrito: pizza con porciones y aditamentos, o slice, y su
/// cantidad. Dos líneas con la misma personalización se muestran juntas.
class LineaCarrito {
  final String productoId;
  final int porciones; // 0 = entera o sin personalizar
  final List<String> aditamentos; // ids de aditamentos activos
  final int cantidad;

  const LineaCarrito({
    required this.productoId,
    this.porciones = 0,
    this.aditamentos = const [],
    this.cantidad = 1,
  });

  /// Clave única de la línea (producto + personalización), sin la cantidad.
  String get clave =>
      '$productoId|$porciones|${(aditamentos.toList()..sort()).join(",")}';

  LineaCarrito copyWith({int? cantidad}) => LineaCarrito(
        productoId: productoId,
        porciones: porciones,
        aditamentos: aditamentos,
        cantidad: cantidad ?? this.cantidad,
      );

  Map<String, dynamic> toJson() => {
        'id': productoId,
        'porciones': porciones,
        'aditamentos': aditamentos,
        'cantidad': cantidad,
      };

  factory LineaCarrito.fromJson(Map<String, dynamic> j) => LineaCarrito(
        productoId: (j['id'] ?? '') as String,
        porciones: (j['porciones'] as num?)?.toInt() ?? 0,
        aditamentos: ((j['aditamentos'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        cantidad: ((j['cantidad'] as num?)?.toInt() ?? 1).clamp(1, 50),
      );
}

/// Texto corto de la personalización: "8 porciones · Con Carne, Choclo".
/// Para slices devuelve una descripción simple; sin extras, "Pizza entera".
String resumenLinea(
  LineaCarrito linea,
  List<Aditamento> catalogo, {
  bool slice = false,
}) {
  if (slice) return 'Porción individual';
  final partes = <String>[
    if (linea.porciones > 0) '${linea.porciones} porciones',
  ];
  final nombres = <String>[
    for (final id in linea.aditamentos)
      for (final a in catalogo)
        if (a.id == id) a.nombre,
  ];
  if (nombres.isNotEmpty) partes.add('Con ${nombres.join(", ")}');
  return partes.isEmpty ? 'Pizza entera' : partes.join(' · ');
}
