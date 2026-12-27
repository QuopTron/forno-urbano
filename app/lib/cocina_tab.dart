import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'cocina_alarmas.dart';
import 'cocina_pedido.dart';
import 'cocina_reglas.dart';
import 'models.dart';
import 'temporizadores_cocina.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Pestaña de cocina (dueño y empleado): aceptar, preparar y hornear.
class CocinaTab extends StatefulWidget {
  const CocinaTab({super.key});

  @override
  State<CocinaTab> createState() => _CocinaTabState();
}

class _CocinaTabState extends State<CocinaTab> {
  List<Pedido>? _orders;
  bool _cargando = true;
  String? _error;
  SafeTimer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar(silencio: false);
    _timer = SafeTimer(const Duration(seconds: 10), () => _cargar(silencio: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar({bool silencio = true}) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    if (!silencio) setState(() { _cargando = true; _error = null; });
    try {
      final list = await Api.adminOrders(token);
      if (!mounted) return;
      setState(() {
        _orders = list;
        _cargando = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!silencio || _orders == null) {
        setState(() {
          _cargando = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _cambiarEstado(Pedido p, String estado) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      await Api.patchOrder(token, p.codigo, estado: estado);
      await _cargar(silencio: true);
      if (mounted) showToast(context, 'Pedido ${p.codigo} actualizado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _aceptar(Pedido p) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      await Api.patchOrder(token, p.codigo, pagoEstado: 'confirmado');
      await _cargar(silencio: true);
      if (mounted) showToast(context, 'Pedido ${p.codigo} confirmado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listos = pedidosDeCocina(_orders ?? const <Pedido>[]);
    return ListenableBuilder(
      listenable: CocinaTemporizadores.instancia,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AlarmasCocina(),
          Row(
            children: [
              const Expanded(
                child: Text('Pedidos en cocina',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: () => _cargar(silencio: false),
                icon: const Icon(Icons.refresh_rounded, color: Brand.rojo),
              ),
            ],
          ),
          Expanded(
            child: _cargando && _orders == null
                ? const LoadingBox(label: 'Cargando cocina...')
                : _error != null && _orders == null
                    ? Center(
                        child: ErrorBox(
                          message: _error!,
                          onRetry: () => _cargar(silencio: false),
                        ),
                      )
                    : listos.isEmpty
                        ? const Center(
                            child: Text('No hay pedidos en cocina.',
                                style: TextStyle(
                                    color: Brand.textoSuave,
                                    fontWeight: FontWeight.w600)),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _cargar(silencio: false),
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: listos.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) => CocinaPedido(
                                pedido: listos[i],
                                onAceptar: _aceptar,
                                onEstado: _cambiarEstado,
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
