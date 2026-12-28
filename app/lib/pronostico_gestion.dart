import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'api.dart';
import 'app_state.dart';
import 'gestion_modelos.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Pronóstico de ventas para los próximos 7 días.
///
/// Es un modelo simple de serie de tiempo: una recta de tendencia sobre las
/// últimas cinco semanas y un factor por día de la semana (la estación
/// semanal, como en un SARIMA sin términos de media móvil). Es una guía,
/// no una promesa: se apoya en el historial de pedidos ya cobrados.
class PronosticoGestion extends StatefulWidget {
  const PronosticoGestion({super.key});

  @override
  State<PronosticoGestion> createState() => _PronosticoGestionState();
}

class _PronosticoGestionState extends State<PronosticoGestion> {
  List<DiaGestion>? _dias;
  String? _error;
  String _moneda = 'Bs';

  static const _nombres = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final estado = AppScope.read(context);
    final token = estado.token;
    _moneda = estado.menu?.negocio.moneda ?? 'Bs';
    if (token == null) return;
    final hoy = DateTime.now();
    String f(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    try {
      final res = await Api.adminGestion(
        token,
        desde: f(DateTime(hoy.year, hoy.month, hoy.day)
            .subtract(const Duration(days: 34))),
        hasta: f(hoy),
      );
      if (mounted) {
        setState(() {
          _dias = res.porDia;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  /// Festivos de Bolivia (fecha ISO) que afectan la demanda. Se usan como
  /// variable externa adicional del SARIMAX.
  static const _festivos = <String>{
    '2026-01-01', '2026-02-16', '2026-02-17', '2026-04-02', '2026-04-03',
    '2026-05-01', '2026-06-04', '2026-06-21', '2026-08-06', '2026-11-02',
    '2026-12-25', '2027-01-01', '2027-02-08', '2027-02-09', '2027-03-25',
    '2027-03-26', '2027-05-01', '2027-06-21', '2027-08-06', '2027-11-02',
    '2027-12-25',
  };

  /// SARIMAX aproximado: regresión lineal con tendencia, estacionalidad
  /// semanal (seno/coseno), un término autorregresivo (AR(1)) y dos variables
  /// externas: los egresos del día y si el día es festivo. Se resuelve por
  /// mínimos cuadrados. Devuelve los 7 montos siguientes.
  List<int> _proyectar(List<DiaGestion> dias) {
    final n = dias.length;
    if (n < 8) return const [];
    const p = 7; // intercepto, tendencia, seno, coseno, AR(1), egresos, festivo
    final X = List.generate(n, (_) => List<double>.filled(p, 0));
    final y = List<double>.generate(n, (i) => dias[i].ventas.toDouble());
    for (var i = 0; i < n; i++) {
      X[i][0] = 1;
      X[i][1] = i.toDouble();
      final ang = 2 * math.pi * i / 7;
      X[i][2] = math.sin(ang);
      X[i][3] = math.cos(ang);
      X[i][4] = i > 0 ? dias[i - 1].ventas.toDouble() : 0;
      X[i][5] = dias[i].egresos.toDouble();
      X[i][6] = _festivos.contains(dias[i].fecha) ? 1 : 0;
    }
    final beta = _minimosCuadrados(X, y, p);
    if (beta == null) return const [];

    final egresosPromedio =
        dias.map((d) => d.egresos.toDouble()).reduce((a, b) => a + b) / n;
    final res = <int>[];
    var lagY = dias[n - 1].ventas.toDouble();
    final ultima = DateTime.tryParse(dias.last.fecha) ?? DateTime.now();
    for (var k = 0; k < 7; k++) {
      final i = n + k;
      final fecha = ultima.add(Duration(days: k + 1));
      final iso = '${fecha.year.toString().padLeft(4, '0')}-'
          '${fecha.month.toString().padLeft(2, '0')}-'
          '${fecha.day.toString().padLeft(2, '0')}';
      final ang = 2 * math.pi * i / 7;
      final features = <double>[
        1,
        i.toDouble(),
        math.sin(ang),
        math.cos(ang),
        lagY,
        egresosPromedio,
        _festivos.contains(iso) ? 1 : 0,
      ];
      var valor = 0.0;
      for (var j = 0; j < p; j++) {
      valor += beta[j] * features[j];
    }
      if (!valor.isFinite || valor < 0) valor = 0;
      res.add(valor.round());
      lagY = valor;
    }
    return res;
  }

  /// Resuelve (X'X)β = X'y por eliminación de Gauss con pivote parcial.
  List<double>? _minimosCuadrados(
      List<List<double>> X, List<double> y, int p) {
    final A = List.generate(p, (_) => List<double>.filled(p, 0));
    final b = List<double>.filled(p, 0);
    final n = X.length;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < p; j++) {
        b[j] += X[i][j] * y[i];
        for (var k = 0; k < p; k++) {
          A[j][k] += X[i][j] * X[i][k];
        }
      }
    }
    final M = List.generate(p, (i) => [...A[i], b[i]]);
    for (var col = 0; col < p; col++) {
      var piv = col;
      var mejor = M[col][col].abs();
      for (var r = col + 1; r < p; r++) {
        if (M[r][col].abs() > mejor) {
          mejor = M[r][col].abs();
          piv = r;
        }
      }
      if (mejor < 1e-12) return null;
      if (piv != col) {
        final tmp = M[col];
        M[col] = M[piv];
        M[piv] = tmp;
      }
      final pv = M[col][col];
      for (var j = col; j <= p; j++) {
      M[col][j] /= pv;
    }
      for (var r = 0; r < p; r++) {
        if (r == col) continue;
        final factor = M[r][col];
        if (factor != 0) {
          for (var j = col; j <= p; j++) {
            M[r][j] -= factor * M[col][j];
          }
        }
      }
    }
    return List<double>.generate(p, (i) => M[i][p]);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(message: _error!);
    if (_dias == null) return const LoadingBox(label: 'Armando el pronóstico...');
    final dias = _dias!;
    final proyeccion = _proyectar(dias);
    if (proyeccion.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Necesitamos al menos dos semanas de ventas para pronosticar.',
          style: TextStyle(color: Brand.textoSuave),
        ),
      );
    }
    final total = proyeccion.fold<int>(0, (a, b) => a + b);
    final ultima = DateTime.tryParse(dias.last.fecha) ?? DateTime.now();
    final maximo = proyeccion.reduce((a, b) => a > b ? a : b);
    final confianza = dias.length >= 21 ? 'Buena' : 'Poca';

    return ListView(
      padding: const EdgeInsets.all(4),
      children: [
        Text('Próximos 7 días', style: Brand.titulo(24, color: Brand.texto)),
        const SizedBox(height: 4),
        Text(
          'Proyección SARIMAX con tendencia, estacionalidad semanal, '
          'término autorregresivo y dos variables externas: egresos y festivos. '
          'Datos: ${dias.length} días de ventas.',
          style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Dato(
                titulo: 'Total estimado',
                valor: formatBs(total, _moneda),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Dato(
                titulo: 'Promedio por día',
                valor: formatBs((total / 7).round(), _moneda),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _Dato(titulo: 'Confianza', valor: confianza)),
          ],
        ),
        const SizedBox(height: 16),
        ...List.generate(7, (k) {
          final fecha = ultima.add(Duration(days: k + 1));
          final valor = proyeccion[k];
          final ancho = maximo == 0 ? 0.0 : valor / maximo;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(_nombres[(fecha.weekday - 1) % 7],
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Brand.texto)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ancho,
                      minHeight: 12,
                      backgroundColor: Brand.crema2,
                      valueColor:
                          const AlwaysStoppedAnimation(Color(0xFF2E7D4F)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 92,
                  child: Text(
                    formatBs(valor, _moneda),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: Brand.texto),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        const Text(
          'Guía para comprar insumos y poner turnos. No reemplaza el registro '
          'real de caja.',
          style: TextStyle(color: Brand.textoSuave, fontSize: 12),
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  final String titulo, valor;
  const _Dato({required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Brand.crema2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Brand.borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo,
                style: const TextStyle(color: Brand.textoSuave, fontSize: 11.5)),
            const SizedBox(height: 4),
            Text(valor,
                style: Brand.titulo(17, color: Brand.texto, alto: 1.1)),
          ],
        ),
      );
}
