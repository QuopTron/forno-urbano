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

  /// Tendencia lineal más factor semanal: devuelve los 7 montos siguientes.
  List<int> _proyectar(List<DiaGestion> dias) {
    final n = dias.length;
    if (n < 8) return const [];
    var sumaX = 0.0, sumaY = 0.0, sumaXX = 0.0, sumaXY = 0.0;
    for (var i = 0; i < n; i++) {
      final y = dias[i].ventas.toDouble();
      sumaX += i;
      sumaY += y;
      sumaXX += i * i;
      sumaXY += i * y;
    }
    final mediaX = sumaX / n, mediaY = sumaY / n;
    final varianza = sumaXX / n - mediaX * mediaX;
    final pendiente = varianza == 0 ? 0.0 : (sumaXY / n - mediaX * mediaY) / varianza;
    double tendencia(int t) => mediaY + pendiente * (t - mediaX);

    // Media de los residuos por día de la semana.
    final sumas = List<double>.filled(7, 0);
    final cuentas = List<int>.filled(7, 0);
    for (var i = 0; i < n; i++) {
      final fecha = DateTime.tryParse(dias[i].fecha);
      if (fecha == null) continue;
      final d = (fecha.weekday - 1) % 7;
      sumas[d] += dias[i].ventas - tendencia(i);
      cuentas[d] += 1;
    }
    final factores =
        List<double>.generate(7, (d) => cuentas[d] == 0 ? 0 : sumas[d] / cuentas[d]);

    final ultima = DateTime.tryParse(dias[n - 1].fecha) ?? DateTime.now();
    return List<int>.generate(7, (k) {
      final fecha = ultima.add(Duration(days: k + 1));
      final valor = tendencia(n + k) + factores[(fecha.weekday - 1) % 7];
      return valor.isFinite && valor > 0 ? valor.round() : 0;
    });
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
          'Proyección con la tendencia de las últimas semanas y el peso de '
          'cada día. Datos: ${dias.length} días de ventas.',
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
