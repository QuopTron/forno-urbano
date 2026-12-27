import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'theme.dart';

/// Centro de Sucre, Bolivia, para el mapa de ubicaciones.
const sucreCentro = LatLng(-19.0478, -65.2592);

/// Mapa interactivo (OpenStreetMap) para marcar un punto en Sucre.
/// Al tocar el mapa llama a [onPunto] con la coordenada elegida.
class MapaUbicacion extends StatelessWidget {
  final double? lat;
  final double? lng;
  final ValueChanged<LatLng> onPunto;
  const MapaUbicacion({super.key, this.lat, this.lng, required this.onPunto});

  @override
  Widget build(BuildContext context) {
    final marcado = lat != null && lng != null;
    return FlutterMap(
      options: MapOptions(
        initialCenter: marcado ? LatLng(lat!, lng!) : sucreCentro,
        initialZoom: 14,
        minZoom: 11,
        maxZoom: 18,
        onTap: (_, punto) => onPunto(punto),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'bo.fornourbano.app',
        ),
        if (marcado)
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(lat!, lng!),
                width: 40,
                height: 40,
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 40,
                  color: Brand.carbon,
                ),
              ),
            ],
          ),
        const SimpleAttributionLayer(
          alignment: Alignment.bottomLeft,
          backgroundColor: Color(0xCCFFFFFF),
          foregroundColor: Brand.textoSuave,
          builder: _textoAtribucion,
        ),
      ],
    );
  }
}

/// Texto fijo de créditos que exige OpenStreetMap.
Widget _textoAtribucion(BuildContext context) => const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text('© OpenStreetMap', style: TextStyle(fontSize: 10)),
    );
