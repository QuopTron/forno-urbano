import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'cabecera_moto.dart';
import 'models.dart';
import 'pedido_moto.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Vista del motociclista: sus pedidos de delivery asignados y su avance.
/// Sin mapa en vivo: solo lista, botones de salida/llegada/entrega y precio.
class VistaMoto extends StatefulWidget {
  const VistaMoto({super.key});

  @override
  State<VistaMoto> createState() => _VistaMotoState();
}

class _VistaMotoState extends State<VistaMoto> {
  List<Pedido>? _pedidos;
  String? _error;
  SafeTimer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = SafeTimer(const Duration(seconds: 12), _cargar);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final lista = await Api.motoPedidos(token);
      if (!mounted) return;
      setState(() {
        _pedidos = lista;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_pedidos == null) setState(() => _error = e.message);
      if (e.status == 401 || e.status == 403) {
        await AppScope.read(context).logout();
      }
    }
  }

  /// Reemplaza en la lista el pedido que devolvió el servidor.
  void _reemplazar(Pedido updated) {
    setState(() {
      _pedidos = _pedidos
          ?.map((o) => o.codigo == updated.codigo ? updated : o)
          .toList();
    });
  }

  Future<void> _accion(Pedido p, String accion) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final updated = await Api.motoAccion(token, p.codigo, accion: accion);
      if (!mounted) return;
      _reemplazar(updated);
      showToast(
          context,
          switch (accion) {
            'salir' => 'Marcaste que saliste a entregar.',
            'llegar' => 'Marcaste que llegaste.',
            _ => 'Pedido entregado.',
          });
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _precio(Pedido p, int precio) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final updated = await Api.motoAccion(token, p.codigo, precio: precio);
      if (!mounted) return;
      _reemplazar(updated);
      showToast(context, 'Precio de delivery guardado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final negocio = AppScope.of(context).menu?.negocio;
    final pedidos = _pedidos ?? const <Pedido>[];
    return Scaffold(
      backgroundColor: Brand.horno,
      body: SafeArea(
        child: Column(
          children: [
            CabeceraMoto(onActualizar: _cargar),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Brand.crema,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: pedidos.isEmpty
                    ? Center(
                        child: _error != null
                            ? ErrorBox(message: _error!, onRetry: _cargar)
                            : const Text(
                                'No tienes pedidos asignados por ahora.',
                                style: TextStyle(
                                    color: Brand.textoSuave,
                                    fontWeight: FontWeight.w600)),
                      )
                    : RefreshIndicator(
                        onRefresh: _cargar,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(14),
                          itemCount: pedidos.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => PedidoMoto(
                            pedido: pedidos[i],
                            moneda: negocio?.moneda ?? 'Bs',
                            precioActivo: negocio?.motoPrecioActivo ?? true,
                            onAccion: _accion,
                            onPrecio: _precio,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
