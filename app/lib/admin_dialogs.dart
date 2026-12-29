import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'app_state.dart';
import 'asignar_moto.dart';
import 'cabecera_horno.dart';
import 'carnet_dialog.dart';
import 'cocina_reglas.dart';
import 'cocina_tab.dart';
import 'gestion_tab.dart';
import 'models.dart';
import 'negocio_tab.dart';
import 'reportar_error_dialog.dart';
import 'sedes_gestion.dart';
import 'theme.dart';
import 'utils.dart';
import 'venta_rapida_dialog.dart';
import 'widgets.dart';

// ============================================================
// PANEL ADMIN (modal con pestañas)
// ============================================================
class AdminDialog extends StatefulWidget {
  const AdminDialog({super.key});

  @override
  State<AdminDialog> createState() => _AdminDialogState();
}

class _AdminDialogState extends State<AdminDialog> {
  int? _tab;

  /// El dueño entra a Pedidos; el empleado, a Cocina.
  int _tabInicial(AppState state) => state.isOwner ? 0 : 1;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final tabs = <({String label, IconData icon, Color color})>[];
    if (state.can('pedidos.ver') ||
        state.can('pedidos.gestionar') ||
        state.can('pagos.confirmar')) {
      tabs.add((
        label: 'Pedidos',
        icon: Icons.receipt_long_rounded,
        color: Brand.rojo
      ));
      tabs.add((
        label: 'Cocina',
        icon: Icons.local_fire_department_rounded,
        color: Brand.amarillo
      ));
    }
    if (state.can('pedidos.gestionar')) {
      tabs.add((
        label: 'Venta rápida',
        icon: Icons.point_of_sale_rounded,
        color: Brand.verdeOscuro
      ));
    }
    if (state.can('productos.gestionar')) {
      tabs.add((
        label: 'Productos',
        icon: Icons.restaurant_menu_rounded,
        color: Brand.naranja
      ));
    }
    if (state.can('qr.gestionar')) {
      tabs.add((
        label: 'QR y pago',
        icon: Icons.qr_code_2_rounded,
        color: Brand.azul
      ));
    }
    if (state.isOwner) {
      tabs.add((
        label: 'Negocio',
        icon: Icons.storefront_rounded,
        color: Brand.verdeOscuro
      ));
      tabs.add((
        label: 'Sedes',
        icon: Icons.location_city_rounded,
        color: Brand.azul
      ));
      tabs.add((
        label: 'Gestión',
        icon: Icons.insights_rounded,
        color: Brand.azul
      ));
      tabs.add((
        label: 'Usuarios',
        icon: Icons.group_rounded,
        color: Brand.morado
      ));
    }
    if (tabs.isEmpty) {
      return AppDialog(
        maxWidth: 460,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandIcon(Icons.block_rounded,
                  color: Brand.rojo, size: 32, padding: 12),
              const SizedBox(height: 10),
              const Text('Tu usuario no tiene acciones asignadas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: Brand.texto)),
              const SizedBox(height: 8),
              const Text('Pide al dueño que te dé permisos.',
                  style: TextStyle(color: Brand.textoSuave)),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      );
    }
    final tab = (_tab ?? _tabInicial(state)).clamp(0, tabs.length - 1);
    final screen = MediaQuery.sizeOf(context);

    return AppDialog(
      maxWidth: 900,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabeceraHorno(
              alto: 112,
              child: Row(
              children: [
                const BrandIcon(Icons.admin_panel_settings_rounded,
                    color: Colors.white, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Panel del local',
                          style: Brand.titulo(22, alto: 1.0, espaciado: -0.2)),
                      Text(
                        '${state.user?.nombre ?? ''} · ${state.isOwner ? 'Acceso total' : 'Empleado'}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Reportar un error',
                  onPressed: () =>
                      abrirReportarError(context, 'Panel del local'),
                  icon: const Icon(Icons.bug_report_outlined,
                      color: Colors.white70),
                ),
                IconButton(
                  tooltip: 'Cerrar sesión',
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      title: '¿Cerrar sesión?',
                      message: 'Tendrás que escribir tu usuario y contraseña otra vez.',
                      confirmLabel: 'Cerrar sesión',
                      icon: Icons.logout_rounded,
                    );
                    if (ok && context.mounted) {
                      await state.logout();
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.white70),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ],
              ),
            ),
            const SizedBox(height: 10),
            // Pestañas
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(tabs.length, (i) {
                  final t = tabs[i];
                  final selected = i == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? t.color.withValues(alpha: 0.12)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? t.color : Brand.borde,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(t.icon, size: 18, color: t.color),
                            const SizedBox(width: 7),
                            Text(t.label,
                                style: TextStyle(
                                    fontWeight: selected
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                    color: selected
                                        ? Brand.texto
                                        : Brand.textoSuave)),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            SizedBox(
              // La cabecera con el horno ocupa más que la fila anterior.
              height: (screen.height * 0.92) - 214,
              child: switch (tabs[tab].label) {
                'Pedidos' => _OrdersTab(key: const ValueKey('orders')),
                'Cocina' => const CocinaTab(key: ValueKey('cocina')),
                'Venta rápida' => const _VentaRapidaTab(key: ValueKey('venta')),
                'Productos' => _ProductsTab(key: const ValueKey('products')),
                'QR y pago' => _QrTab(key: const ValueKey('qr')),
                'Negocio' => const NegocioTab(key: ValueKey('negocio')),
                'Sedes' => const SedesGestion(key: ValueKey('sedes')),
                'Gestión' => const GestionTab(key: ValueKey('gestion')),
                _ => _UsersTab(key: const ValueKey('users')),
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// Pestaña: Venta rápida en el local
// ------------------------------------------------------------
class _VentaRapidaTab extends StatelessWidget {
  const _VentaRapidaTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandIcon(Icons.point_of_sale_rounded,
                color: Brand.verdeOscuro, size: 34, padding: 14),
            const SizedBox(height: 12),
            const Text('Cobrar en el local',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Brand.texto)),
            const SizedBox(height: 6),
            const Text(
              'Solo la carta, sin datos del cliente. El cobro queda como recojo '
              'pagado y entregado, y suma a las ventas de tu cuenta.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.textoSuave),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Brand.verdeOscuro),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const VentaRapidaDialog(),
              ),
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: const Text('Nueva venta'),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// Pestaña: Pedidos
// ------------------------------------------------------------
class _OrdersTab extends StatefulWidget {
  const _OrdersTab({super.key});

  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  List<Pedido>? _orders;
  bool _cargando = true;
  String? _error;
  String _filtro = 'todos';
  List<({int id, String nombre, String telefono})> _motos = const [];
  bool _motosCargadas = false;
  SafeTimer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar(silencio: false);
    _timer = SafeTimer(const Duration(seconds: 12), () => _cargar(silencio: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar({bool silencio = true}) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    if (!silencio) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final list = await Api.adminOrders(token);
      if (!mounted) return;
      setState(() {
        _orders = list;
        _cargando = false;
        _error = null;
      });
      _cargarMotos();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!silencio || _orders == null) {
        setState(() {
          _cargando = false;
          _error = e.message;
        });
      }
      if (e.status == 401) {
        await state.logout();
        if (mounted) Navigator.of(context).pop();
      }
    }
  }

  /// Trae los motociclistas activos una vez para poder asignar pedidos.
  Future<void> _cargarMotos() async {
    if (_motosCargadas) return;
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null || !state.can('pedidos.gestionar')) return;
    _motosCargadas = true;
    try {
      final lista = await Api.adminMotos(token);
      if (mounted) setState(() => _motos = lista);
    } catch (_) {
      _motosCargadas = false;
    }
  }

  /// Asigna o quita el motociclista de un pedido de delivery.
  Future<void> _asignarMoto(Pedido p, int? motoId) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final updated = await Api.patchOrder(token, p.codigo,
          motoId: motoId, quitarMoto: motoId == null);
      if (!mounted) return;
      setState(() {
        _orders = _orders
            ?.map((o) => o.codigo == updated.codigo ? updated : o)
            .toList();
      });
      if (mounted) {
        showToast(
            context,
            motoId == null
                ? 'Motociclista quitado.'
                : 'Pedido asignado al motociclista.');
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  List<({String value, String label, Color color})> get _filtros => const [
        (value: 'todos', label: 'Todos', color: Brand.texto),
        (value: 'por_confirmar', label: 'Por confirmar', color: Brand.azul),
        (value: 'confirmado', label: 'Confirmados', color: Brand.morado),
        (value: 'en_preparacion', label: 'En preparación', color: Brand.amarillo),
        (value: 'en_camino', label: 'En camino', color: Brand.azul),
        (value: 'listo_recojo', label: 'Listos', color: Brand.verdeOscuro),
        (value: 'entregado', label: 'Entregados', color: Brand.verdeOscuro),
        (value: 'cancelado', label: 'Cancelados', color: Brand.rojo),
      ];

  bool _pasaFiltro(Pedido p) {
    switch (_filtro) {
      case 'todos':
        return true;
      case 'por_confirmar':
        return p.pagoEstado == 'en_revision' ||
            p.estado == 'esperando_pago' ||
            p.estado == 'por_confirmar';
      default:
        return p.estado == _filtro;
    }
  }

  Future<void> _cambiarEstado(Pedido p, String? estado) async {
    if (estado == null || estado == p.estado) return;
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final updated = await Api.patchOrder(token, p.codigo, estado: estado);
      if (!mounted) return;
      setState(() {
        _orders = _orders
            ?.map((o) => o.codigo == updated.codigo ? updated : o)
            .toList();
      });
      if (mounted) showToast(context, 'Estado actualizado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _confirmarPago(Pedido p, bool aceptar) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    // En efectivo: aceptar el pedido o marcar el dinero como recibido.
    final esEfectivo = p.esEfectivo;
    final porConfirmar = esEfectivo && p.estado == 'por_confirmar';
    final conCuanto = p.pagaCon == null
        ? 'el monto exacto'
        : 'con ${formatBs(p.pagaCon!)}';
    final ok = await confirmDialog(
      context,
      title: aceptar
          ? (porConfirmar
              ? '¿Aceptar el pedido?'
              : (esEfectivo ? '¿Recibiste el efectivo?' : '¿Aceptar el pago?'))
          : (porConfirmar || esEfectivo
              ? '¿Rechazar el pedido?'
              : '¿Rechazar el pago?'),
      message: aceptar
          ? (porConfirmar
              ? 'El pedido ${p.codigo} pasará a confirmado. El cliente paga $conCuanto en efectivo al recibir.'
              : (esEfectivo
                  ? 'El pedido ${p.codigo} quedará con el pago en efectivo confirmado.'
                  : 'El pedido ${p.codigo} pasará a confirmado y se preparará.'))
          : (esEfectivo
              ? 'El pedido ${p.codigo} se cancelará.'
              : 'El pedido ${p.codigo} volverá a "esperando pago" para que el cliente suba otro comprobante.'),
      confirmLabel: aceptar
          ? (porConfirmar
              ? 'Aceptar pedido'
              : (esEfectivo ? 'Recibí el efectivo' : 'Aceptar pago'))
          : 'Rechazar',
      danger: !aceptar,
      icon: aceptar ? Icons.verified_rounded : Icons.report_problem_rounded,
    );
    if (!ok) return;
    try {
      final updated = await Api.patchOrder(token, p.codigo,
          pagoEstado: aceptar ? 'confirmado' : 'rechazado');
      if (!mounted) return;
      setState(() {
        _orders = _orders
            ?.map((o) => o.codigo == updated.codigo ? updated : o)
            .toList();
      });
      if (mounted) {
        showToast(
            context,
            aceptar
                ? (esEfectivo ? 'Pedido actualizado.' : 'Pago aceptado.')
                : (esEfectivo ? 'Pedido cancelado.' : 'Pago rechazado.'));
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _verComprobante(Pedido p) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final resultado = await showDialog<String>(
      context: context,
      builder: (_) => ProofDialog(
        pedido: p,
        token: token,
        puedeConfirmar: state.can('pagos.confirmar'),
      ),
    );
    if (resultado != null && mounted) {
      setState(() {
        _orders = _orders?.map((o) {
          if (o.codigo != p.codigo) return o;
          return Pedido(
            codigo: o.codigo,
            nombre: o.nombre,
            telefono: o.telefono,
            metodo: o.metodo,
            direccion: o.direccion,
            notas: o.notas,
            items: o.items,
            total: o.total,
            estado: resultado == 'confirmado' ? 'confirmado' : 'esperando_pago',
            pagoEstado: resultado,
            tieneComprobante: true,
            creadoEn: o.creadoEn,
          );
        }).toList();
      });
      await _cargar();
    }
  }

  Future<void> _editarPedido(Pedido p) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => OrderEditDialog(token: token, pedido: p),
    );
    if (ok == true && mounted) {
      await _cargar();
      if (mounted) showToast(context, 'Pedido actualizado.');
    }
  }

  Future<void> _borrarPedido(Pedido p) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await confirmDialog(
      context,
      title: '¿Borrar el pedido ${p.codigo}?',
      message:
          'Se eliminará el pedido y su comprobante. Esta acción no se puede deshacer.',
      confirmLabel: 'Borrar pedido',
      danger: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminDeleteOrder(token, p.codigo);
      if (!mounted) return;
      setState(() {
        _orders = _orders?.where((o) => o.codigo != p.codigo).toList();
      });
      if (state.activeOrder?.codigo == p.codigo) {
        await state.setActiveOrder(null);
      }
      if (mounted) showToast(context, 'Pedido borrado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final moneda = state.menu?.negocio.moneda ?? 'Bs';
    final puedePagos = state.can('pagos.confirmar');
    final puedeGestionar = state.can('pedidos.gestionar');
    final todos = _orders ?? const <Pedido>[];
    final filtrados = todos.where(_pasaFiltro).toList();
    final porRevisar = todos
        .where((p) =>
            (p.pagoEstado == 'en_revision' || p.estado == 'por_confirmar') &&
            p.estado != 'cancelado')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ..._filtros.map((f) {
                final selected = _filtro == f.value;
                final count = f.value == 'todos'
                    ? todos.length
                    : todos.where((p) {
                        switch (f.value) {
                          case 'por_confirmar':
                            return p.pagoEstado == 'en_revision' ||
                                p.estado == 'esperando_pago' ||
                                p.estado == 'por_confirmar';
                          default:
                            return p.estado == f.value;
                        }
                      }).length;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: selected,
                    onSelected: (_) => setState(() => _filtro = f.value),
                    avatar: Icon(
                      f.value == 'todos'
                          ? Icons.list_alt_rounded
                          : estadoIcon(f.value == 'por_confirmar'
                              ? 'pago_en_revision'
                              : f.value),
                      size: 16,
                      color: f.color,
                    ),
                    label: Text('${f.label} ($count)',
                        style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w500,
                            fontSize: 12.5)),
                    selectedColor: f.color.withValues(alpha: 0.15),
                    side: BorderSide(
                        color: selected ? f.color : Brand.borde),
                    showCheckmark: false,
                  ),
                );
              }),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: () => _cargar(silencio: false),
                icon: const Icon(Icons.refresh_rounded, color: Brand.rojo),
              ),
            ],
          ),
        ),
        if (porRevisar > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Brand.azul.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Brand.azul.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.fact_check_rounded,
                      color: Brand.azul, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      porRevisar == 1
                          ? 'Hay 1 pedido esperando tu revisión.'
                          : 'Hay $porRevisar pedidos esperando tu revisión.',
                      style: const TextStyle(
                          color: Brand.texto, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: _cargando && _orders == null
              ? const LoadingBox(label: 'Cargando pedidos...')
              : _error != null && _orders == null
                  ? Center(
                      child: ErrorBox(
                        message: _error!,
                        onRetry: () => _cargar(silencio: false),
                      ),
                    )
                  : filtrados.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const BrandIcon(Icons.inbox_rounded,
                                  color: Brand.textoSuave,
                                  size: 34,
                                  padding: 14),
                              const SizedBox(height: 10),
                              Text(
                                todos.isEmpty
                                    ? 'Todavía no hay pedidos.'
                                    : 'No hay pedidos con este filtro.',
                                style: const TextStyle(
                                    color: Brand.textoSuave,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _cargar(silencio: false),
                          child: ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: filtrados.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) => _OrderCard(
                              pedido: filtrados[i],
                              moneda: moneda,
                              puedePagos: puedePagos,
                              puedeGestionar: puedeGestionar,
                              motos: _motos,
                              onVerComprobante: _verComprobante,
                              onConfirmarPago: _confirmarPago,
                              onCambiarEstado: _cambiarEstado,
                              onEditar: _editarPedido,
                              onBorrar: _borrarPedido,
                              onAsignarMoto: _asignarMoto,
                            ),
                          ),
                        ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Pedido pedido;
  final String moneda;
  final bool puedePagos;
  final bool puedeGestionar;
  final Future<void> Function(Pedido) onVerComprobante;
  final Future<void> Function(Pedido, bool) onConfirmarPago;
  final Future<void> Function(Pedido, String?) onCambiarEstado;
  final Future<void> Function(Pedido) onEditar;
  final Future<void> Function(Pedido) onBorrar;
  final List<({int id, String nombre, String telefono})> motos;
  final Future<void> Function(Pedido, int?) onAsignarMoto;

  const _OrderCard({
    required this.pedido,
    required this.moneda,
    required this.puedePagos,
    required this.puedeGestionar,
    required this.motos,
    required this.onVerComprobante,
    required this.onConfirmarPago,
    required this.onCambiarEstado,
    required this.onEditar,
    required this.onBorrar,
    required this.onAsignarMoto,
  });

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final enRevision = p.pagoEstado == 'en_revision';
    final esEfectivo = p.esEfectivo;
    final esperaEfectivo = esEfectivo && p.estado == 'por_confirmar';
    final mostrarPagoBotones = puedePagos &&
        ((enRevision && p.tieneComprobante) || esperaEfectivo) &&
        p.estado != 'cancelado';
    final puedeCobrar = puedePagos &&
        esEfectivo &&
        p.pagoEstado == 'pendiente' &&
        p.estado != 'por_confirmar' &&
        p.estado != 'cancelado';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: enRevision ? Brand.azul.withValues(alpha: 0.5) : Brand.borde,
          width: enRevision ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BrandIcon(
                p.metodo == 'delivery'
                    ? Icons.delivery_dining_rounded
                    : Icons.storefront_rounded,
                color: p.metodo == 'delivery' ? Brand.naranja : Brand.verdeOscuro,
                size: 18,
                padding: 7,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.codigo,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            color: Brand.texto)),
                    Text(
                      '${formatFechaHora(p.creadoEn)} · ${p.metodo == 'delivery' ? 'Delivery' : 'Recojo'} · ${esEfectivo ? 'Efectivo' : 'QR'}',
                      style: const TextStyle(
                          color: Brand.textoSuave, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatBs(p.total, moneda),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: Brand.rojo)),
                  const SizedBox(height: 3),
                  StatusBadge(
                    label: pagoLabels[p.pagoEstado] ?? p.pagoEstado,
                    color: pagoColor(p.pagoEstado),
                    icon: p.pagoEstado == 'confirmado'
                        ? Icons.verified_rounded
                        : p.pagoEstado == 'rechazado'
                            ? Icons.report_problem_rounded
                            : p.pagoEstado == 'en_revision'
                                ? Icons.hourglass_top_rounded
                                : Icons.schedule_rounded,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_rounded,
                      size: 16, color: Brand.rojo),
                  const SizedBox(width: 4),
                  Text(p.nombre,
                      style: const TextStyle(
                          color: Brand.texto, fontWeight: FontWeight.w700)),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone_rounded,
                      size: 16, color: Brand.verdeOscuro),
                  const SizedBox(width: 4),
                  Text(p.telefono,
                      style: const TextStyle(color: Brand.texto)),
                ],
              ),
            ],
          ),
          if (p.direccion != null && p.direccion!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_rounded,
                    size: 16, color: Brand.rojo),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(p.direccion!,
                      style: const TextStyle(color: Brand.texto)),
                ),
              ],
            ),
          ],
          if (p.notas != null && p.notas!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.edit_note_rounded,
                    size: 16, color: Brand.amarillo),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(p.notas!,
                      style: const TextStyle(
                          color: Brand.texto, fontStyle: FontStyle.italic)),
                ),
              ],
            ),
          ],
          if (p.recojoHora != null && p.recojoHora!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    size: 16, color: Brand.azul),
                const SizedBox(width: 4),
                Text('Recojo para las ${p.recojoHora}',
                    style: const TextStyle(color: Brand.texto)),
              ],
            ),
          ],
          if (p.envio > 0 || esEfectivo) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (p.envio > 0) 'Envío: ${formatBs(p.envio, moneda)}',
                if (esEfectivo && p.pagaCon != null)
                  'Paga con ${formatBs(p.pagaCon!, moneda)}${p.cambio != null ? ' · Cambio ${formatBs(p.cambio!, moneda)}' : ''}'
                else if (esEfectivo)
                  'Efectivo: monto exacto',
              ].join(' · '),
              style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5),
            ),
          ],
          if (p.motoId != null &&
              (p.estado == 'entregado' || p.estado == 'cancelado')) ...[
            const SizedBox(height: 4),
            Text(
              'Moto: ${motoNombre(p.motoId, motos)}'
              '${p.motoEstado.isNotEmpty ? ' · ${textoMotoEstado(p.motoEstado)}' : ''}'
              '${p.motoPrecio != null ? ' · Delivery ${formatBs(p.motoPrecio!, moneda)}' : ''}',
              style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: p.items
                .map((it) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Brand.crema,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Brand.borde),
                      ),
                      child: Text('${it.cantidad}x ${it.nombre}',
                          style: const TextStyle(
                              fontSize: 12, color: Brand.texto)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (puedeGestionar &&
                  p.metodo == 'delivery' &&
                  p.estado != 'cancelado' &&
                  p.estado != 'entregado')
                AsignarMoto(
                  pedido: p,
                  motos: motos,
                  moneda: moneda,
                  onCambiar: onAsignarMoto,
                ),
              StatusBadge(
                label: estadoLabels[p.estado] ?? p.estado,
                color: estadoColor(p.estado),
                icon: estadoIcon(p.estado),
              ),
              if (p.tieneComprobante)
                OutlinedButton.icon(
                  onPressed: () => onVerComprobante(p),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text('Ver comprobante'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              if (mostrarPagoBotones) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Brand.verdeOscuro,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  onPressed: () => onConfirmarPago(p, true),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(esEfectivo ? 'Aceptar pedido' : 'Aceptar pago'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.rojo,
                    side: const BorderSide(color: Brand.rojo),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  onPressed: () => onConfirmarPago(p, false),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Rechazar'),
                ),
              ],
              if (puedeCobrar)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Brand.verdeOscuro,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  onPressed: () => onConfirmarPago(p, true),
                  icon: const Icon(Icons.payments_rounded, size: 18),
                  label: const Text('Recibí el efectivo'),
                ),
              if (puedeGestionar) ...[
                OutlinedButton.icon(
                  onPressed: () => onEditar(p),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Editar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.azul,
                    side: const BorderSide(color: Brand.azul),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => onBorrar(p),
                  icon: const Icon(Icons.delete_rounded, size: 18),
                  label: const Text('Borrar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.rojo,
                    side: const BorderSide(color: Brand.rojo),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
              if (puedeGestionar)
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('estado-${p.codigo}-${p.estado}'),
                    initialValue: p.estado,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'Cambiar estado',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    style: const TextStyle(
                        color: Brand.texto,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                    items: estadoLabels.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value,
                                  style: const TextStyle(
                                      fontSize: 13, color: Brand.texto)),
                            ))
                        .toList(),
                    onChanged: (v) => onCambiarEstado(p, v),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Diálogo: ver comprobante
// ------------------------------------------------------------
class ProofDialog extends StatefulWidget {
  final Pedido pedido;
  final String token;
  final bool puedeConfirmar;
  const ProofDialog({
    super.key,
    required this.pedido,
    required this.token,
    required this.puedeConfirmar,
  });

  @override
  State<ProofDialog> createState() => _ProofDialogState();
}

class _ProofDialogState extends State<ProofDialog> {
  Uint8List? _bytes;
  bool _cargando = true;
  String? _error;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final bytes = await Api.adminProof(widget.token, widget.pedido.codigo);
      if (mounted) setState(() => _bytes = bytes);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _resolver(bool aceptar) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final p = widget.pedido;
    final ok = await confirmDialog(
      context,
      title: aceptar ? '¿Aceptar el pago?' : '¿Rechazar el pago?',
      message: aceptar
          ? 'El pedido ${p.codigo} pasará a confirmado.'
          : 'El pedido ${p.codigo} volverá a esperar un comprobante nuevo.',
      confirmLabel: aceptar ? 'Aceptar pago' : 'Rechazar pago',
      danger: !aceptar,
      icon: aceptar ? Icons.verified_rounded : Icons.report_problem_rounded,
    );
    if (!ok) return;
    setState(() => _procesando = true);
    try {
      await Api.patchOrder(token, p.codigo,
          pagoEstado: aceptar ? 'confirmado' : 'rechazado');
      if (mounted) Navigator.of(context).pop(aceptar ? 'confirmado' : 'rechazado');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        showToast(context, e.message, error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pedido;
    final puede = widget.puedeConfirmar &&
        p.pagoEstado == 'en_revision' &&
        p.estado != 'cancelado';
    return ModalShell(
      title: 'Comprobante ${p.codigo}',
      icon: Icons.receipt_long_rounded,
      iconColor: Brand.azul,
      maxWidth: 560,
      footer: puede
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Brand.rojo,
                        side: const BorderSide(color: Brand.rojo)),
                    onPressed: _procesando ? null : () => _resolver(false),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Rechazar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Brand.verdeOscuro),
                    onPressed: _procesando ? null : () => _resolver(true),
                    icon: _procesando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_rounded),
                    label: const Text('Aceptar pago'),
                  ),
                ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.borde),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${p.nombre} · ${p.telefono}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Brand.texto)),
                const SizedBox(height: 2),
                Text(
                  'Total: ${formatBs(p.total)} · ${pagoLabels[p.pagoEstado] ?? p.pagoEstado}',
                  style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_cargando)
            const LoadingBox(label: 'Cargando comprobante...')
          else if (_error != null)
            ErrorBox(message: _error!, onRetry: _cargar)
          else if (_bytes != null)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Brand.borde),
              ),
              child: BytesImage(_bytes!, height: 380),
            )
          else
            const Text('Sin comprobante.'),
          if (_bytes != null) ...[
            const SizedBox(height: 6),
            const Text('Pellizca o usa la rueda para hacer zoom.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.textoSuave, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Diálogo: editar datos del pedido
// ------------------------------------------------------------
class OrderEditDialog extends StatefulWidget {
  final String token;
  final Pedido pedido;
  const OrderEditDialog({super.key, required this.token, required this.pedido});

  @override
  State<OrderEditDialog> createState() => _OrderEditDialogState();
}

class _OrderEditDialogState extends State<OrderEditDialog> {
  late final TextEditingController _nombre;
  late final TextEditingController _telefono;
  late final TextEditingController _direccion;
  late final TextEditingController _notas;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.pedido.nombre);
    _telefono = TextEditingController(text: widget.pedido.telefono);
    _direccion = TextEditingController(text: widget.pedido.direccion ?? '');
    _notas = TextEditingController(text: widget.pedido.notas ?? '');
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _direccion.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().length < 2) {
      setState(() => _error = 'Escribe el nombre del cliente.');
      return;
    }
    final digitos = _telefono.text.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 6) {
      setState(() => _error = 'Escribe un teléfono válido.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await Api.patchOrder(
        widget.token,
        widget.pedido.codigo,
        nombre: _nombre.text.trim(),
        telefono: _telefono.text.trim(),
        direccion: _direccion.text.trim(),
        notas: _notas.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar el pedido.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: 'Editar pedido ${widget.pedido.codigo}',
      icon: Icons.edit_note_rounded,
      iconColor: Brand.azul,
      maxWidth: 480,
      footer: FilledButton.icon(
        onPressed: _guardando ? null : _guardar,
        icon: _guardando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.save_rounded),
        label: Text(_guardando ? 'Guardando...' : 'Guardar cambios'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre del cliente',
              prefixIcon: Icon(Icons.person_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Teléfono / WhatsApp',
              prefixIcon: Icon(Icons.phone_rounded, color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _direccion,
            decoration: const InputDecoration(
              labelText: 'Dirección de entrega (opcional)',
              prefixIcon: Icon(Icons.location_on_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notas,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notas (opcional)',
              prefixIcon: Icon(Icons.edit_note_rounded, color: Brand.amarillo),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            ErrorBox(message: _error!),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Pestaña: QR y pago
// ------------------------------------------------------------
class _QrTab extends StatefulWidget {
  const _QrTab({super.key});

  @override
  State<_QrTab> createState() => _QrTabState();
}

class _QrTabState extends State<_QrTab> {
  final _nota = TextEditingController();
  Uint8List? _qr;
  bool _cargandoQr = true;
  String? _qrError;
  bool _subiendo = false;
  bool _quitando = false;
  bool _guardando = false;
  bool _notaInicializada = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_notaInicializada) {
      _notaInicializada = true;
      _nota.text = AppScope.read(context).config.pagoNota;
      _cargarQr();
    }
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _cargarQr() async {
    final state = AppScope.read(context);
    if (!state.config.qrDisponible) {
      setState(() {
        _cargandoQr = false;
        _qr = null;
      });
      return;
    }
    setState(() {
      _cargandoQr = true;
      _qrError = null;
    });
    try {
      final bytes = await Api.getQr();
      if (mounted) setState(() => _qr = bytes);
    } on ApiException catch (e) {
      if (mounted) setState(() => _qrError = e.message);
    } finally {
      if (mounted) setState(() => _cargandoQr = false);
    }
  }

  Future<void> _subirQr() async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    try {
      final dataUrl = await pickImageDataUrl(maxWidth: 1000, quality: 88);
      if (dataUrl == null || !mounted) return;
      setState(() => _subiendo = true);
      await Api.adminUploadQr(token, dataUrl);
      await state.refreshConfig();
      await _cargarQr();
      if (mounted) showToast(context, 'QR actualizado.');
    } catch (e) {
      if (mounted) {
        showToast(context, e.toString().replaceFirst('Exception: ', ''),
            error: true);
      }
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  Future<void> _quitarQr() async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await confirmDialog(
      context,
      title: '¿Quitar el QR de pago?',
      message:
          'Los clientes no verán el QR hasta que subas uno nuevo. Los pedidos ya creados se mantienen.',
      confirmLabel: 'Quitar QR',
      danger: true,
      icon: Icons.qr_code_2_rounded,
    );
    if (!ok) return;
    setState(() => _quitando = true);
    try {
      await Api.adminDeleteQr(token);
      await state.refreshConfig();
      await _cargarQr();
      if (mounted) showToast(context, 'QR quitado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _quitando = false);
    }
  }

  Future<void> _guardarNota() async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    setState(() => _guardando = true);
    try {
      final nueva = await Api.adminSaveSettings(token, _nota.text);
      await state.refreshConfig();
      if (!mounted) return;
      _nota.text = nueva;
      showToast(context, 'Nota de pago guardada.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tieneQr = _qr != null;
    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Brand.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandIcon(Icons.qr_code_2_rounded,
                      color: Brand.azul, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('QR de pago del local',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: Brand.texto)),
                  ),
                  if (tieneQr)
                    StatusBadge(
                      label: 'QR cargado',
                      color: Brand.verdeOscuro,
                      icon: Icons.check_circle_rounded,
                    )
                  else
                    const StatusBadge(
                      label: 'Sin QR',
                      color: Brand.rojo,
                      icon: Icons.error_outline_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_cargandoQr)
                const LoadingBox(label: 'Cargando QR...')
              else if (_qr != null)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Brand.borde),
                      ),
                      child: BytesImage(_qr!, height: 264),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Brand.crema,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Brand.borde),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_2_rounded,
                          size: 46, color: Brand.textoSuave),
                      const SizedBox(height: 8),
                      Text(_qrError ?? 'Todavía no cargaste el QR de pago.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Brand.textoSuave)),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _subiendo ? null : _subirQr,
                icon: _subiendo
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.upload_rounded),
                label: Text(_subiendo
                    ? 'Subiendo...'
                    : tieneQr
                        ? 'Cambiar QR de pago'
                        : 'Subir QR de pago'),
              ),
              if (tieneQr) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.rojo,
                    side: const BorderSide(color: Brand.rojo),
                  ),
                  onPressed: _quitando ? null : _quitarQr,
                  icon: _quitando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Brand.rojo))
                      : const Icon(Icons.delete_outline_rounded),
                  label: Text(_quitando ? 'Quitando...' : 'Quitar QR'),
                ),
              ],
              const SizedBox(height: 6),
              const Text(
                'Sube la foto o captura del QR de tu banco. Los clientes lo verán al pagar.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Brand.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  BrandIcon(Icons.notes_rounded, color: Brand.amarillo, size: 20),
                  SizedBox(width: 8),
                  Text('Nota para el cliente',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: Brand.texto)),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nota,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText:
                      'Ej: Paga el total y sube la captura. Si pagas por otro banco, avísanos por WhatsApp.',
                ),
              ),
              FilledButton.icon(
                onPressed: _guardando ? null : _guardarNota,
                icon: _guardando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_rounded),
                label: Text(_guardando ? 'Guardando...' : 'Guardar nota'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ------------------------------------------------------------
// Pestaña: Usuarios (solo dueño)
// ------------------------------------------------------------
class _UsersTab extends StatefulWidget {
  const _UsersTab({super.key});

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  List<Usuario>? _usuarios;
  List<Accion> _acciones = const [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await Api.adminUsers(token);
      if (!mounted) return;
      setState(() {
        _usuarios = res.usuarios;
        _acciones = res.acciones;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _nuevo() async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => UserDialog(token: token, acciones: _acciones),
    );
    if (ok == true) await _cargar();
  }

  Future<void> _editar(Usuario u) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => UserDialog(token: token, acciones: _acciones, usuario: u),
    );
    if (ok == true) await _cargar();
  }

  Future<void> _toggleActivo(Usuario u, bool activo) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    try {
      final updated =
          await Api.adminUpdateUser(token, u.id, activo: activo);
      if (!mounted) return;
      setState(() {
        _usuarios = _usuarios
            ?.map((x) => x.id == updated.id ? updated : x)
            .toList();
      });
      if (mounted) {
        showToast(context, activo ? 'Usuario activado.' : 'Usuario desactivado.');
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _borrar(Usuario u) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await confirmDialog(
      context,
      title: '¿Borrar a ${u.nombre}?',
      message: 'Se eliminará el usuario @${u.usuario} y ya no podrá entrar.',
      confirmLabel: 'Borrar',
      danger: true,
      icon: Icons.person_remove_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminDeleteUser(token, u.id);
      if (mounted) {
        showToast(context, 'Usuario borrado.');
        await _cargar();
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  String _nombreAccion(String id) {
    for (final a in _acciones) {
      if (a.id == id) return a.nombre;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (_cargando && _usuarios == null) {
      return const LoadingBox(label: 'Cargando usuarios...');
    }
    if (_error != null && _usuarios == null) {
      return Center(child: ErrorBox(message: _error!, onRetry: _cargar));
    }
    final users = _usuarios ?? const <Usuario>[];
    final equipo = users.where((u) => !u.esCliente).toList();
    final clientes = users.where((u) => u.esCliente).toList();
    final filas = <Object>[
      'Equipo del local',
      ...equipo,
      'Clientes',
      if (clientes.isEmpty) '_vacio_clientes' else ...clientes,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Gestiona al equipo del local y a los clientes registrados.',
                style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _nuevo,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Nuevo usuario'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.separated(
            itemCount: filas.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final f = filas[i];
              if (f is String) {
                if (f == '_vacio_clientes') {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Text('Todavía no hay clientes registrados.',
                        style:
                            TextStyle(color: Brand.textoSuave, fontSize: 13)),
                  );
                }
                final esEquipo = f == 'Equipo del local';
                final n = esEquipo ? equipo.length : clientes.length;
                return Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12, bottom: 2),
                  child: Row(
                    children: [
                      Icon(
                          esEquipo
                              ? Icons.badge_rounded
                              : Icons.people_alt_rounded,
                          size: 18,
                          color: esEquipo ? Brand.morado : Brand.azul),
                      const SizedBox(width: 6),
                      Text('$f ($n)',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Brand.texto)),
                    ],
                  ),
                );
              }
              final u = f as Usuario;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Brand.borde),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: (u.esDueno
                                  ? Brand.rojo
                                  : u.esCliente
                                      ? Brand.azul
                                      : Brand.morado)
                              .withValues(alpha: 0.14),
                          child: Text(
                            u.nombre.isNotEmpty
                                ? u.nombre[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: u.esDueno
                                    ? Brand.rojo
                                    : u.esCliente
                                        ? Brand.azul
                                        : Brand.morado),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(u.nombre,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: Brand.texto)),
                                  ),
                                  const SizedBox(width: 6),
                                  StatusBadge(
                                    label: u.esDueno
                                        ? 'Dueño'
                                        : u.esCliente
                                            ? 'Cliente'
                                            : u.esMotociclista
                                                ? 'Motociclista'
                                                : 'Empleado',
                                    color: u.esDueno
                                        ? Brand.rojo
                                        : u.esCliente
                                            ? Brand.azul
                                            : u.esMotociclista
                                                ? Brand.verdeOscuro
                                                : Brand.morado,
                                    icon: u.esDueno
                                        ? Icons.star_rounded
                                        : u.esCliente
                                            ? Icons.person_rounded
                                            : u.esMotociclista
                                                ? Icons.delivery_dining_rounded
                                                : Icons.badge_rounded,
                                  ),
                                  if (!u.activo) ...[
                                    const SizedBox(width: 4),
                                    const StatusBadge(
                                      label: 'Inactivo',
                                      color: Brand.textoSuave,
                                      icon: Icons.block_rounded,
                                    ),
                                  ],
                                ],
                              ),
                              Text('@${u.usuario}',
                                  style: const TextStyle(
                                      color: Brand.textoSuave, fontSize: 13)),
                              if (u.telefono != null && u.telefono!.isNotEmpty)
                                Text('Tel: ${u.telefono}',
                                    style: const TextStyle(
                                        color: Brand.textoSuave,
                                        fontSize: 12.5)),
                              if (u.ci.isNotEmpty)
                                Text('CI: ${u.ci}',
                                    style: const TextStyle(
                                        color: Brand.textoSuave,
                                        fontSize: 12.5)),
                            ],
                          ),
                        ),
                        if (!u.esDueno) ...[
                          if (u.esMotociclista)
                            IconButton(
                              tooltip: u.carnetSubido
                                  ? 'Ver carnet'
                                  : 'Sin carnet subido',
                              onPressed: u.carnetSubido
                                  ? () {
                                      final token =
                                          AppScope.read(context).token;
                                      if (token == null) return;
                                      verCarnet(context, token, u.id, u.nombre);
                                    }
                                  : null,
                              icon: Icon(
                                u.carnetSubido
                                    ? Icons.badge_rounded
                                    : Icons.badge_outlined,
                                color: u.carnetSubido
                                    ? Brand.verdeOscuro
                                    : Brand.textoSuave,
                              ),
                            ),
                          Switch(
                            value: u.activo,
                            activeThumbColor: Brand.verdeOscuro,
                            onChanged: (v) => _toggleActivo(u, v),
                          ),
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => _editar(u),
                            icon: const Icon(Icons.edit_rounded,
                                color: Brand.azul),
                          ),
                          IconButton(
                            tooltip: 'Borrar',
                            onPressed: () => _borrar(u),
                            icon: const Icon(Icons.delete_rounded,
                                color: Brand.rojo),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (u.esDueno)
                      const Text('Acceso total a todas las acciones.',
                          style: TextStyle(
                              color: Brand.textoSuave, fontSize: 12.5))
                    else if (u.esCliente)
                      const Text(
                          'Cuenta de cliente: puede pedir y ver sus pedidos.',
                          style: TextStyle(
                              color: Brand.textoSuave, fontSize: 12.5))
                    else if (u.permisos.isEmpty)
                      const Text('Sin acciones asignadas.',
                          style: TextStyle(
                              color: Brand.textoSuave, fontSize: 12.5))
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: u.permisos
                            .map((p) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Brand.morado.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Brand.morado
                                            .withValues(alpha: 0.25)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.check_circle_rounded,
                                          size: 13, color: Brand.morado),
                                      const SizedBox(width: 4),
                                      Text(_nombreAccion(p),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Brand.texto,
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ))
                            .toList(),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        if ((state.user?.id ?? 0) > 0)
          const SizedBox(height: 4),
      ],
    );
  }
}

// ------------------------------------------------------------
// Diálogo: crear / editar usuario
// ------------------------------------------------------------
class UserDialog extends StatefulWidget {
  final String token;
  final List<Accion> acciones;
  final Usuario? usuario;
  const UserDialog({
    super.key,
    required this.token,
    required this.acciones,
    this.usuario,
  });

  @override
  State<UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<UserDialog> {
  late final TextEditingController _nombre;
  late final TextEditingController _usuario;
  late final TextEditingController _telefono;
  late final TextEditingController _ci;
  final _pass = TextEditingController();
  final Set<String> _permisos = {};
  late String _rol;
  String? _carnetNuevo;   // foto nueva elegida, en data URL
  bool _tieneCarnet = false;
  bool _eligiendo = false;
  bool _verPass = false;
  bool _guardando = false;
  String? _error;

  bool get _esEdicion => widget.usuario != null;

  @override
  void initState() {
    super.initState();
    final u = widget.usuario;
    _nombre = TextEditingController(text: u?.nombre ?? '');
    _usuario = TextEditingController(text: u?.usuario ?? '');
    _telefono = TextEditingController(text: u?.telefono ?? '');
    _ci = TextEditingController(text: u?.ci ?? '');
    _tieneCarnet = u?.carnetSubido == true;
    _rol = u?.esCliente == true
        ? 'cliente'
        : (u?.esMotociclista == true ? 'motociclista' : 'empleado');
    if (u != null) _permisos.addAll(u.permisos);
  }

  @override
  void dispose() {
    _nombre.dispose();
    _usuario.dispose();
    _telefono.dispose();
    _ci.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().length < 2) {
      setState(() => _error = 'Escribe el nombre.');
      return;
    }
    if (!_esEdicion) {
      final usr = _usuario.text.trim().toLowerCase();
      if (usr.length < 3 ||
          usr.length > 24 ||
          !RegExp(r'^[a-z0-9._]+$').hasMatch(usr)) {
        setState(() =>
            _error = 'El usuario debe tener de 3 a 24 letras o números, sin espacios.');
        return;
      }
      if (_pass.text.length < 4) {
        setState(() => _error = 'La contraseña debe tener al menos 4 caracteres.');
        return;
      }
    } else if (_pass.text.isNotEmpty && _pass.text.length < 4) {
      setState(() => _error = 'La contraseña debe tener al menos 4 caracteres.');
      return;
    }
    final digitos = _telefono.text.replaceAll(RegExp(r'\D'), '');
    if (_telefono.text.trim().isNotEmpty && digitos.length < 6) {
      setState(() => _error = 'Escribe un teléfono válido.');
      return;
    }
    // El motociclista se registra con su carnet: el dueño responde por él.
    if (_rol == 'motociclista' && _ci.text.trim().isEmpty) {
      setState(() => _error = 'Escribe el carnet del motociclista.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      if (_esEdicion) {
        await Api.adminUpdateUser(
          widget.token,
          widget.usuario!.id,
          nombre: _nombre.text.trim(),
          password: _pass.text.isEmpty ? null : _pass.text,
          permisos: _rol == 'cliente' ? null : _permisos.toList(),
          telefono: _telefono.text.trim(),
          ci: _ci.text.trim(),
          carnet: _carnetNuevo,
        );
      } else {
        await Api.adminCreateUser(
          widget.token,
          nombre: _nombre.text.trim(),
          usuario: _usuario.text.trim().toLowerCase(),
          password: _pass.text,
          permisos: _rol == 'cliente' ? const [] : _permisos.toList(),
          rol: _rol,
          telefono: _telefono.text.trim(),
          ci: _ci.text.trim(),
          carnet: _carnetNuevo,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar el usuario.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _elegirCarnet() async {
    if (_eligiendo) return;
    setState(() => _eligiendo = true);
    try {
      final foto = await pickImageDataUrl(maxWidth: 1280, quality: 78);
      if (foto != null && mounted) setState(() => _carnetNuevo = foto);
    } catch (e) {
      final texto = e.toString().replaceFirst('Exception: ', '');
      if (mounted) setState(() => _error = texto);
    } finally {
      if (mounted) setState(() => _eligiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: _esEdicion ? 'Editar usuario' : 'Nuevo usuario',
      icon: _esEdicion ? Icons.manage_accounts_rounded : Icons.person_add_alt_1_rounded,
      iconColor: Brand.morado,
      maxWidth: 500,
      footer: FilledButton.icon(
        onPressed: _guardando ? null : _guardar,
        icon: _guardando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.save_rounded),
        label: Text(_guardando
            ? 'Guardando...'
            : _esEdicion
                ? 'Guardar cambios'
                : 'Crear usuario'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre completo',
              prefixIcon: Icon(Icons.person_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _usuario,
            enabled: !_esEdicion,
            decoration: InputDecoration(
              labelText: 'Usuario para entrar',
              hintText: 'Ej: caja',
              prefixIcon: const Icon(Icons.alternate_email_rounded,
                  color: Brand.morado),
              helperText: _esEdicion
                  ? 'El usuario no se puede cambiar.'
                  : 'De 3 a 24 letras o números, sin espacios.',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Teléfono / WhatsApp (opcional)',
              prefixIcon: Icon(Icons.phone_rounded, color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _pass,
            obscureText: !_verPass,
            decoration: InputDecoration(
              labelText: _esEdicion
                  ? 'Nueva contraseña (opcional)'
                  : 'Contraseña',
              prefixIcon: const Icon(Icons.key_rounded, color: Brand.amarillo),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _verPass = !_verPass),
                icon: Icon(
                  _verPass
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: Brand.textoSuave,
                ),
              ),
            ),
          ),
          if (!_esEdicion) ...[
            const SizedBox(height: 14),
            const Text('Tipo de usuario',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: Brand.texto)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _RolBtn(
                    label: 'Empleado',
                    sub: 'Trabaja en el local',
                    icon: Icons.badge_rounded,
                    color: Brand.morado,
                    selected: _rol == 'empleado',
                    onTap: () => setState(() => _rol = 'empleado'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RolBtn(
                    label: 'Motociclista',
                    sub: 'Reparte los pedidos',
                    icon: Icons.delivery_dining_rounded,
                    color: Brand.verdeOscuro,
                    selected: _rol == 'motociclista',
                    onTap: () => setState(() => _rol = 'motociclista'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RolBtn(
                    label: 'Cliente',
                    sub: 'Pide y ve sus pedidos',
                    icon: Icons.person_rounded,
                    color: Brand.azul,
                    selected: _rol == 'cliente',
                    onTap: () => setState(() => _rol = 'cliente'),
                  ),
                ),
              ],
            ),
          ],
          if (_rol == 'motociclista') ...[
            const SizedBox(height: 14),
            TextField(
              controller: _ci,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Carnet de identidad',
                hintText: 'Ej: 7654321 LP',
                prefixIcon: Icon(Icons.badge_rounded, color: Brand.verdeOscuro),
                helperText: 'Obligatorio para registrar al motociclista.',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 84,
                  height: 60,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Brand.crema2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Brand.borde),
                  ),
                  child: _carnetNuevo != null
                      ? Image.memory(base64Decode(_carnetNuevo!.split(',').last),
                          fit: BoxFit.cover)
                      : Icon(
                          _tieneCarnet
                              ? Icons.check_circle_rounded
                              : Icons.badge_outlined,
                          color: _tieneCarnet
                              ? Brand.verdeOscuro
                              : Brand.textoSuave,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _eligiendo ? null : _elegirCarnet,
                    icon: const Icon(Icons.photo_camera_rounded, size: 18),
                    label: Text(
                      _eligiendo
                          ? 'Abriendo...'
                          : _tieneCarnet
                              ? 'Cambiar foto del carnet'
                              : 'Subir foto del carnet',
                    ),
                  ),
                ),
              ],
            ),
            if (_tieneCarnet && _carnetNuevo == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Ya tiene una foto de carnet guardada.',
                    style: TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
              ),
          ],
          if (_rol != 'cliente') ...[
          const SizedBox(height: 14),
          const Text('Acciones permitidas',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: Brand.texto)),
          const SizedBox(height: 6),
          ...widget.acciones.map((a) {
            final activo = _permisos.contains(a.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() {
                  if (activo) {
                    _permisos.remove(a.id);
                  } else {
                    _permisos.add(a.id);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: activo
                        ? Brand.morado.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: activo ? Brand.morado : Brand.borde),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        activo
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: activo ? Brand.morado : Brand.textoSuave,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(a.nombre,
                            style: const TextStyle(
                                color: Brand.texto, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          ] else ...[
            const SizedBox(height: 12),
            const Text(
                'Los clientes solo pueden hacer pedidos y ver los suyos.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 6),
            ErrorBox(message: _error!),
          ],
        ],
      ),
    );
  }
}

class _RolBtn extends StatelessWidget {
  final String label;
  final String sub;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _RolBtn({
    required this.label,
    required this.sub,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.10) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Brand.borde,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: selected ? color : Brand.textoSuave),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w900 : FontWeight.w700,
                          color: Brand.texto)),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 18,
                  color: selected ? color : Brand.borde,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(sub,
                style: const TextStyle(
                    color: Brand.textoSuave, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// Pestaña: Productos (menú editable)
// ------------------------------------------------------------
class _ProductsTab extends StatefulWidget {
  const _ProductsTab({super.key});

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  List<Producto>? _productos;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final menu = await Api.getMenu();
      if (!mounted) return;
      setState(() {
        _productos = menu.productos;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = 'No se pudo cargar el menú.';
        });
      }
    }
  }

  Future<void> _recargarTodo() async {
    await AppScope.read(context).reloadPublic();
    await _cargar();
  }

  Future<void> _nuevo() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => ProductDialog(token: token),
    );
    if (ok == true) await _recargarTodo();
  }

  Future<void> _editar(Producto p) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => ProductDialog(token: token, producto: p),
    );
    if (ok == true) await _recargarTodo();
  }

  Future<void> _borrar(Producto p) async {
    final state = AppScope.read(context);
    final token = state.token;
    if (token == null) return;
    final ok = await confirmDialog(
      context,
      title: '¿Borrar ${p.nombre}?',
      message:
          'El producto ya no aparecerá en el menú. Los pedidos anteriores no cambian.',
      confirmLabel: 'Borrar producto',
      danger: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminDeleteProduct(token, p.id);
      if (!mounted) return;
      showToast(context, 'Producto borrado.');
      await _recargarTodo();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final moneda = state.menu?.negocio.moneda ?? 'Bs';
    if (_cargando && _productos == null) {
      return const LoadingBox(label: 'Cargando productos...');
    }
    if (_error != null && _productos == null) {
      return Center(child: ErrorBox(message: _error!, onRetry: _cargar));
    }
    final productos = _productos ?? const <Producto>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Agrega, edita o borra pizzas, slices y sus precios. Los cambios se ven al instante en la tienda.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _nuevo,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nuevo producto'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: productos.isEmpty
              ? const Center(
                  child: Text('No hay productos en el menú.',
                      style: TextStyle(color: Brand.textoSuave)),
                )
              : ListView.separated(
                  itemCount: productos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final p = productos[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Brand.borde),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ProductImage(p.imagen,
                                width: 64, height: 64),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(p.nombre,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: Brand.texto)),
                                    if (p.destacado)
                                      const StatusBadge(
                                        label: 'Destacado',
                                        color: Brand.amarillo,
                                        icon: Icons.star_rounded,
                                      ),
                                    if (p.categoria == 'slice')
                                      const StatusBadge(
                                        label: 'Slice',
                                        color: Brand.naranja,
                                        icon: Icons.local_fire_department_rounded,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(formatBs(p.precio, moneda),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: Brand.rojo)),
                                if (p.ingredientes.isNotEmpty)
                                  Text(
                                    p.ingredientes.join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Brand.textoSuave,
                                        fontSize: 12.5),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => _editar(p),
                            icon: const Icon(Icons.edit_rounded,
                                color: Brand.azul),
                          ),
                          IconButton(
                            tooltip: 'Borrar',
                            onPressed: () => _borrar(p),
                            icon: const Icon(Icons.delete_rounded,
                                color: Brand.rojo),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// Diálogo: crear / editar producto
// ------------------------------------------------------------
class ProductDialog extends StatefulWidget {
  final String token;
  final Producto? producto;
  const ProductDialog({super.key, required this.token, this.producto});

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  late final TextEditingController _nombre;
  late final TextEditingController _precio;
  late final TextEditingController _ingredientes;
  late String _categoria;
  late bool _destacado;
  String? _imagenActual;
  String? _imagenDataUrl;
  Uint8List? _nuevaImagen;
  bool _guardando = false;
  String? _error;

  bool get _esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _nombre = TextEditingController(text: p?.nombre ?? '');
    _precio = TextEditingController(text: p != null ? '${p.precio}' : '');
    _ingredientes =
        TextEditingController(text: p?.ingredientes.join(', ') ?? '');
    _categoria = p?.categoria == 'slice' ? 'slice' : 'pizzas';
    _destacado = p?.destacado ?? false;
    _imagenActual = p?.imagen;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _precio.dispose();
    _ingredientes.dispose();
    super.dispose();
  }

  Future<void> _elegirImagen() async {
    try {
      final dataUrl = await pickImageDataUrl(maxWidth: 1000, quality: 82);
      if (dataUrl == null || !mounted) return;
      setState(() {
        _imagenDataUrl = dataUrl;
        _nuevaImagen = base64Decode(dataUrl.split(',').last);
        _imagenActual = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() =>
            _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    if (nombre.length < 2) {
      setState(() => _error = 'Escribe el nombre del producto.');
      return;
    }
    final precio = int.tryParse(_precio.text.trim());
    if (precio == null || precio < 0) {
      setState(() => _error = 'Escribe un precio válido (solo números).');
      return;
    }
    final ing = _ingredientes.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      if (_esEdicion) {
        await Api.adminUpdateProduct(
          widget.token,
          widget.producto!.id,
          nombre: nombre,
          categoria: _categoria,
          ingredientes: ing,
          precio: precio,
          destacado: _destacado,
          imagen: _imagenDataUrl,
        );
      } else {
        await Api.adminCreateProduct(
          widget.token,
          nombre: nombre,
          categoria: _categoria,
          ingredientes: ing,
          precio: precio,
          destacado: _destacado,
          imagen: _imagenDataUrl,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar el producto.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: _esEdicion ? 'Editar producto' : 'Nuevo producto',
      icon: Icons.local_pizza_rounded,
      iconColor: Brand.naranja,
      maxWidth: 500,
      footer: FilledButton.icon(
        onPressed: _guardando ? null : _guardar,
        icon: _guardando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.save_rounded),
        label: Text(_guardando
            ? 'Guardando...'
            : _esEdicion
                ? 'Guardar cambios'
                : 'Crear producto'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: Brand.crema2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Brand.borde),
            ),
            clipBehavior: Clip.antiAlias,
            child: _nuevaImagen != null
                ? Image.memory(_nuevaImagen!, fit: BoxFit.cover)
                : ProductImage(_imagenActual ?? '', fit: BoxFit.cover),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _guardando ? null : _elegirImagen,
            icon: const Icon(Icons.image_rounded),
            label: Text(_esEdicion ? 'Cambiar imagen' : 'Elegir imagen'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              hintText: 'Ej: Pizza Napolitana',
              prefixIcon: Icon(Icons.local_pizza_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _precio,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Precio (Bs)',
                    prefixIcon: Icon(Icons.payments_rounded,
                        color: Brand.verdeOscuro),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _categoria,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    prefixIcon: Icon(Icons.category_rounded,
                        color: Brand.naranja),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'pizzas', child: Text('Pizza')),
                    DropdownMenuItem(
                        value: 'slice', child: Text('Slice / promo')),
                  ],
                  onChanged: (v) => setState(() => _categoria = v ?? 'pizzas'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ingredientes,
            decoration: const InputDecoration(
              labelText: 'Ingredientes',
              hintText: 'Jamón, Queso',
              prefixIcon: Icon(Icons.list_alt_rounded, color: Brand.azul),
              helperText: 'Sepáralos con comas.',
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _destacado,
            activeThumbColor: Brand.amarillo,
            title: const Text('Destacado',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: Brand.texto)),
            subtitle: const Text('Muestra la etiqueta "Más pedida" en el menú.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
            onChanged: (v) => setState(() => _destacado = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            ErrorBox(message: _error!),
          ],
        ],
      ),
    );
  }
}
