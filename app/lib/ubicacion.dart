/// Ubicación guardada por el cliente (casa, oficina u otro lugar).
/// Se marca en el mapa de Sucre y se usa para el delivery.
class Ubicacion {
  final int id;
  final String etiqueta;
  final String nombre;
  final String direccion;
  final double? lat;
  final double? lng;

  const Ubicacion({
    required this.id,
    required this.etiqueta,
    required this.nombre,
    required this.direccion,
    this.lat,
    this.lng,
  });

  factory Ubicacion.fromJson(Map<String, dynamic> j) => Ubicacion(
        id: (j['id'] as num?)?.toInt() ?? 0,
        etiqueta: j['etiqueta'] as String? ?? 'otro',
        nombre: j['nombre'] as String? ?? '',
        direccion: j['direccion'] as String? ?? '',
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
      );

  /// True si el lugar tiene un punto marcado en el mapa.
  bool get tienePunto => lat != null && lng != null;

  /// Nombre corto de la etiqueta para mostrar en la app.
  String get etiquetaVisible => switch (etiqueta) {
        'casa' => 'Casa',
        'oficina' => 'Oficina',
        _ => 'Otro lugar',
      };
}
