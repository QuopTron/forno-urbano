import 'package:flutter/material.dart';
import 'admin_dialogs.dart';
import 'app_state.dart';
import 'auth_dialogs.dart';
import 'barra_burbuja.dart';
import 'cabecera_cliente.dart';
import 'menu_cliente.dart';
import 'models.dart';
import 'order_dialogs.dart';
import 'theme.dart';
import 'utils.dart';
import 'vista_carrito.dart';

/// Vista del cliente con sesión: menú adaptable al dispositivo y barra
/// flotante tipo burbuja para carrito, pedidos y cuenta.
class VistaCliente extends StatelessWidget {
  const VistaCliente({super.key});

  /// Abre la vista propia del carrito; si el cliente confirma, va al pago.
  Future<void> _abrirCarrito(BuildContext context) async {
    final estado = AppScope.read(context);
    if (estado.carrito.isEmpty) {
      showToast(context, 'Tu carrito está vacío. Agrega una pizza primero.');
      return;
    }
    final pedido = await Navigator.of(context).push<Pedido>(
      MaterialPageRoute(builder: (_) => const VistaCarrito()),
    );
    if (pedido != null && context.mounted) await _abrirPago(context, pedido);
  }

  Future<void> _abrirPago(BuildContext context, [Pedido? pedido]) async {
    final estado = AppScope.read(context);
    final actual = pedido ?? estado.activeOrder;
    if (actual == null) {
      await _abrirSeguimiento(context);
      return;
    }
    final res = await showDialog<String>(
      context: context,
      builder: (_) => PayDialog(pedido: actual),
    );
    if (res == 'track' && context.mounted) await _abrirSeguimiento(context);
  }

  Future<void> _abrirSeguimiento(BuildContext context) async {
    final estado = AppScope.read(context);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => TrackDialog(codigoInicial: estado.activeOrder?.codigo),
    );
    if (res == 'pay' && estado.activeOrder != null && context.mounted) {
      await _abrirPago(context, estado.activeOrder);
    }
  }

  Future<void> _abrirCuenta(BuildContext context) async {
    final estado = AppScope.read(context);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => const AccountDialog(),
    );
    if (!context.mounted) return;
    if (res == 'orders') {
      await _abrirSeguimiento(context);
    } else if (res == 'admin') {
      await showDialog<void>(context: context, builder: (_) => const AdminDialog());
    } else if (res == 'logout') {
      showToast(context, 'Sesión cerrada.');
    }
    await estado.refreshActiveOrder();
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final negocio = estado.menu?.negocio;
    final nombre = estado.user?.nombre ?? '';
    return Scaffold(
      backgroundColor: Brand.horno,
      body: Stack(
        children: [
          Column(
            children: [
              CabeceraCliente(negocio: negocio, nombre: nombre),
              const Expanded(child: MenuCliente()),
            ],
          ),
          // Barra burbuja flotante con las acciones del cliente.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Center(
                  child: BarraBurbuja(
                    carritoCount: estado.cartCount,
                    tienePedido: estado.activeOrder != null,
                    onMenu: () {},
                    onCarrito: () => _abrirCarrito(context),
                    onPedidos: () => _abrirSeguimiento(context),
                    onCuenta: () => _abrirCuenta(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
