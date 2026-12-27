/// Aditamento que el dueño puede activar para las pizzas (ej. carne, choclo).
/// El catálogo viene de `data/menu.json`; el precio se suma a la pizza.
class Aditamento {
  final String id;
  final String nombre;
  final int precio;
  final bool activo;

  const Aditamento({
    required this.id,
    required this.nombre,
    required this.precio,
    this.activo = true,
  });

  factory Aditamento.fromJson(Map<String, dynamic> j, {bool activo = true}) =>
      Aditamento(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        precio: (j['precio'] as num?)?.toInt() ?? 0,
        activo: activo,
      );
}
