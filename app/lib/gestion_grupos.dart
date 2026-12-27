// Grupos de egresos y lectores JSON compartidos de la pestaña Gestión.

/// Grupos de egresos permitidos (igual que el backend).
const List<String> gruposEgreso = [
  'insumos',
  'personal',
  'servicios',
  'delivery',
  'otros',
];

String etiquetaGrupo(String g) => switch (g) {
      'insumos' => 'Insumos',
      'personal' => 'Personal',
      'servicios' => 'Servicios',
      'delivery' => 'Delivery',
      'otros' => 'Otros',
      _ => g,
    };

int aEntero(dynamic v) => (v as num?)?.toInt() ?? 0;

Map<String, dynamic> aMapa(dynamic v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

List<Map<String, dynamic>> aListaMapa(dynamic v) =>
    (v as List? ?? const []).map(aMapa).toList();
