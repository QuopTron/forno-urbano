/// Sede del local (una o más) con su ubicación en el mapa y su horario.
class Sede {
  final int id;
  final String nombre;
  final String direccion;
  final String horario;
  final double? lat;
  final double? lng;
  final bool activo;

  const Sede({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.horario,
    this.lat,
    this.lng,
    this.activo = true,
  });

  bool get tienePunto => lat != null && lng != null;

  factory Sede.fromJson(Map<String, dynamic> j) => Sede(
        id: (j['id'] as num?)?.toInt() ?? 0,
        nombre: j['nombre'] as String? ?? '',
        direccion: j['direccion'] as String? ?? '',
        horario: j['horario'] as String? ?? '',
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        activo: j['activo'] != false,
      );
}
