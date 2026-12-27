import 'dart:math' as math;
import 'models.dart';

/// Reglas de envío del lado de la app: copian a backend/src/checkout_reglas.rs
/// para mostrar el precio antes de confirmar el pedido.

/// Distancia aproximada en km entre dos puntos (fórmula de Haversine).
double distanciaKm(double lat1, double lng1, double lat2, double lng2) {
  const radioTierraKm = 6371.0;
  final p1 = lat1 * math.pi / 180;
  final p2 = lat2 * math.pi / 180;
  final dp = (lat2 - lat1) * math.pi / 180;
  final dl = (lng2 - lng1) * math.pi / 180;
  final a = math.pow(math.sin(dp / 2), 2) +
      math.cos(p1) * math.cos(p2) * math.pow(math.sin(dl / 2), 2);
  return 2 * radioTierraKm * math.asin(math.sqrt(a.toDouble()));
}

/// Precio de envío según el modo del negocio y el punto del cliente.
/// Sin coordenadas se cobra solo el precio base.
int calcularEnvio(Negocio? negocio, {double? lat, double? lng}) {
  if (negocio == null) return 0;
  final base = negocio.deliveryPrecio;
  final latLocal = negocio.mapaLat;
  final lngLocal = negocio.mapaLng;
  if (negocio.deliveryModo == 'fijo' ||
      lat == null ||
      lng == null ||
      latLocal == null ||
      lngLocal == null) {
    return base;
  }
  final km = distanciaKm(latLocal, lngLocal, lat, lng).clamp(0.0, 60.0);
  final porKm = base + (km * negocio.deliveryPorKm).ceil();
  return negocio.deliveryModo == 'por_km' ? porKm : (base + porKm + 1) ~/ 2;
}

/// Hora de recojo "HH:MM" según los minutos de anticipación (null = ya).
String? horaRecojo(int? minutos) {
  if (minutos == null) return null;
  final d = DateTime.now().add(Duration(minutes: minutos));
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}
