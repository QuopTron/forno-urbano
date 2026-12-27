import 'models.dart';

/// Grupo de cocina de un pedido: qué hacer con él ahora.
String grupoCocina(Pedido p) {
  switch (p.estado) {
    case 'por_confirmar':
    case 'pago_en_revision':
      return 'por_aceptar';
    case 'confirmado':
      return 'por_preparar';
    case 'en_preparacion':
      return 'en_horno';
    default:
      return 'fuera';
  }
}

/// Pedidos que la cocina debe atender, los más antiguos primero.
List<Pedido> pedidosDeCocina(List<Pedido> todos) {
  // El servidor manda los más nuevos primero; se invierte para atender
  // primero al que llegó antes.
  return todos.where((p) => grupoCocina(p) != 'fuera').toList().reversed.toList();
}

const _grupoLabels = <String, String>{
  'por_aceptar': 'Por aceptar',
  'por_preparar': 'Por preparar',
  'en_horno': 'En el horno',
};

String grupoLabel(String grupo) => _grupoLabels[grupo] ?? '';

/// Texto visible del avance del motociclista.
String textoMotoEstado(String estado) {
  switch (estado) {
    case 'asignado':
      return 'Asignado';
    case 'salio':
      return 'Salió a entregar';
    case 'llego':
      return 'Llegó';
    case 'entrego':
      return 'Entregado';
    default:
      return '';
  }
}

/// Convierte segundos a "MM:SS" (o "H:MM:SS" si pasa de una hora).
String formatoCuenta(int segundos) {
  final s = segundos < 0 ? 0 : segundos;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final r = s % 60;
  String dos(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${dos(m)}:${dos(r)}' : '${dos(m)}:${dos(r)}';
}
