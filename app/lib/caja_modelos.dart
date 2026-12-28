import 'gestion_grupos.dart';

/// Modelos de egresos y caja de la Fase 6.

class Egreso {
  final int id, monto;
  final String grupo, descripcion, fecha;
  const Egreso({
    required this.id,
    required this.grupo,
    required this.descripcion,
    required this.monto,
    required this.fecha,
  });
  factory Egreso.fromJson(Map<String, dynamic> j) => Egreso(
        id: aEntero(j['id']),
        grupo: j['grupo'] as String? ?? '',
        descripcion: j['descripcion'] as String? ?? '',
        monto: aEntero(j['monto']),
        fecha: j['fecha'] as String? ?? '',
      );
}

/// Ingreso manual del dueño (no pedido).
class Ingreso {
  final int id, monto;
  final String descripcion, fecha;
  const Ingreso({
    required this.id,
    required this.descripcion,
    required this.monto,
    required this.fecha,
  });
  factory Ingreso.fromJson(Map<String, dynamic> j) => Ingreso(
        id: aEntero(j['id']),
        descripcion: j['descripcion'] as String? ?? '',
        monto: aEntero(j['monto']),
        fecha: j['fecha'] as String? ?? '',
      );
}

class SesionCaja {
  final int id, montoInicial;
  final String abiertaEn;
  final String? cerradaEn, nota;
  final int? montoEsperado, montoContado, diferencia;
  const SesionCaja({
    required this.id,
    required this.abiertaEn,
    required this.montoInicial,
    this.cerradaEn,
    this.montoEsperado,
    this.montoContado,
    this.diferencia,
    this.nota,
  });

  /// True si la sesión todavía no tiene cierre.
  bool get abierta => cerradaEn == null;

  factory SesionCaja.fromJson(Map<String, dynamic> j) => SesionCaja(
        id: aEntero(j['id']),
        abiertaEn: j['abierta_en'] as String? ?? '',
        montoInicial: aEntero(j['monto_inicial']),
        cerradaEn: j['cerrada_en'] as String?,
        montoEsperado: (j['monto_esperado'] as num?)?.toInt(),
        montoContado: (j['monto_contado'] as num?)?.toInt(),
        diferencia: (j['diferencia'] as num?)?.toInt(),
        nota: j['nota'] as String?,
      );
}

class EstadoCaja {
  final SesionCaja? abierta;
  final int efectivoSesion;
  final List<SesionCaja> arqueos;
  const EstadoCaja({
    required this.abierta,
    required this.efectivoSesion,
    required this.arqueos,
  });
  factory EstadoCaja.fromJson(Map<String, dynamic> j) => EstadoCaja(
        abierta:
            j['abierta'] is Map ? SesionCaja.fromJson(aMapa(j['abierta'])) : null,
        efectivoSesion: aEntero(j['efectivo_sesion']),
        arqueos: aListaMapa(j['arqueos']).map(SesionCaja.fromJson).toList(),
      );
}
