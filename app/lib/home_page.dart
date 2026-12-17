import 'package:flutter/material.dart';
import 'admin_dialogs.dart';
import 'app_state.dart';
import 'auth_dialogs.dart';
import 'models.dart';
import 'order_dialogs.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _menuKey = GlobalKey();

  Future<void> _abrirCarrito() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      await _abrirAuth();
      return;
    }
    if (state.cart.isEmpty) {
      showToast(context, 'Tu carrito está vacío. Agrega una pizza primero.');
      return;
    }
    final pedido = await showDialog<Pedido>(
      context: context,
      builder: (_) => const CartDialog(),
    );
    if (pedido != null && mounted) {
      await _abrirPago(pedido);
    }
  }

  Future<void> _abrirPago([Pedido? pedido]) async {
    final state = AppScope.read(context);
    final actual = pedido ?? state.activeOrder;
    if (actual == null) {
      await _abrirSeguimiento();
      return;
    }
    final res = await showDialog<String>(
      context: context,
      builder: (_) => PayDialog(pedido: actual),
    );
    if (!mounted) return;
    if (res == 'track') await _abrirSeguimiento();
  }

  Future<void> _abrirSeguimiento() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      await _abrirAuth();
      return;
    }
    final res = await showDialog<String>(
      context: context,
      builder: (_) => TrackDialog(codigoInicial: state.activeOrder?.codigo),
    );
    if (!mounted) return;
    if (res == 'pay' && state.activeOrder != null) {
      await _abrirPago(state.activeOrder);
    }
  }

  Future<void> _abrirAuth() async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const AuthDialog(),
    );
    if (ok == true && mounted) {
      showToast(context, 'Sesión iniciada.');
      await state.refreshActiveOrder();
    }
  }

  Future<void> _abrirCuenta() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      await _abrirAuth();
      return;
    }
    final res = await showDialog<String>(
      context: context,
      builder: (_) => const AccountDialog(),
    );
    if (!mounted) return;
    if (res == 'orders') {
      await _abrirSeguimiento();
    } else if (res == 'admin') {
      await _abrirAdmin();
    } else if (res == 'logout') {
      showToast(context, 'Sesión cerrada.');
    }
    await state.refreshActiveOrder();
  }

  Future<void> _abrirAdmin() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => const LoginDialog(),
      );
      if (ok != true || !mounted) return;
    }
    if (mounted) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AdminDialog(),
      );
    }
    await state.refreshActiveOrder();
  }

  void _abrirComoPedir() {
    showDialog<void>(context: context, builder: (_) => const HowToDialog());
  }

  void _irAlMenu() {
    final ctx = _menuKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final negocio = state.menu?.negocio;
    final moneda = negocio?.moneda ?? 'Bs';

    return Scaffold(
      floatingActionButton: state.loading || state.menu == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (state.isLogged && state.cartCount > 0) ...[
                  FloatingActionButton.extended(
                    heroTag: 'fab-cart',
                    backgroundColor: Brand.rojo,
                    foregroundColor: Colors.white,
                    onPressed: _abrirCarrito,
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.shopping_bag_rounded),
                        Positioned(
                          right: -10,
                          top: -8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: Brand.amarillo,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${state.cartCount}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Brand.carbon),
                            ),
                          ),
                        ),
                      ],
                    ),
                    label: Text('Ver pedido · ${formatBs(state.cartTotal, moneda)}'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (negocio != null)
                  FloatingActionButton(
                    heroTag: 'fab-wa',
                    mini: true,
                    tooltip: 'Escribir por WhatsApp',
                    backgroundColor: Brand.verde,
                    foregroundColor: Colors.white,
                    onPressed: () => openWhatsapp(negocio.whatsapp,
                        'Hola Forno Urbano, quiero hacer un pedido.'),
                    child: const Icon(Icons.chat_rounded),
                  ),
              ],
            ),
      body: SafeArea(
        child: state.loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BrandIcon(Icons.local_pizza_rounded,
                        color: Brand.rojo, size: 38, padding: 16, filled: true),
                    SizedBox(height: 14),
                    Text('Cargando Forno Urbano...',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Brand.texto)),
                  ],
                ),
              )
            : state.menu == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const BrandIcon(Icons.wifi_off_rounded,
                                color: Brand.rojo, size: 36, padding: 14),
                            const SizedBox(height: 12),
                            const Text('No se pudo cargar la app',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Brand.texto)),
                            const SizedBox(height: 6),
                            Text(
                              state.loadError ?? 'Revisa tu conexión a internet.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Brand.textoSuave),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: state.init,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 120),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 12),
                              _TopBar(
                                onTrack: _abrirSeguimiento,
                                onCart: _abrirCarrito,
                                onCuenta: _abrirCuenta,
                                onAdmin: _abrirAdmin,
                              ),
                              const SizedBox(height: 18),
                              _Hero(
                                onVerMenu: _irAlMenu,
                                onComoPedir: _abrirComoPedir,
                                onPedir: _abrirCarrito,
                                onCuenta: _abrirCuenta,
                              ),
                              const SizedBox(height: 16),
                              _InfoStrip(negocio: negocio),
                              const SizedBox(height: 22),
                              if ((state.menu!.promociones).isNotEmpty)
                                _PromoCard(promo: state.menu!.promociones.first),
                              if ((state.menu!.promociones).isNotEmpty)
                                const SizedBox(height: 26),
                              _MenuSection(
                                key: _menuKey,
                                pizzas: state.pizzas,
                                moneda: moneda,
                              ),
                              const SizedBox(height: 30),
                              _HowToSection(onVerMas: _abrirComoPedir),
                              const SizedBox(height: 30),
                              _Footer(
                                negocio: negocio,
                                onAdmin: _abrirAdmin,
                                onAccount: _abrirCuenta,
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
      ),
    );
  }
}

// ============================================================
// BARRA SUPERIOR
// ============================================================
class _TopBar extends StatelessWidget {
  final VoidCallback onTrack;
  final VoidCallback onCart;
  final VoidCallback onCuenta;
  final VoidCallback onAdmin;
  const _TopBar({
    required this.onTrack,
    required this.onCart,
    required this.onCuenta,
    required this.onAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cartCount = state.cartCount;
    final hasOrder = state.activeOrder != null;

    return Row(
      children: [
        const BrandIcon(Icons.local_pizza_rounded,
            color: Brand.rojo, size: 26, padding: 10, filled: true),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Forno Urbano',
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Brand.texto,
                      letterSpacing: -0.3)),
              Text('Pizzas Artesanales',
                  style: TextStyle(fontSize: 12, color: Brand.textoSuave)),
            ],
          ),
        ),
        if (state.isLogged) ...[
          _IconAction(
            icon: Icons.receipt_long_rounded,
            tooltip: 'Mis pedidos',
            color: Brand.amarillo,
            badge: hasOrder ? true : null,
            badgeColor: Brand.amarillo,
            onTap: onTrack,
          ),
          const SizedBox(width: 6),
          _IconAction(
            icon: Icons.shopping_bag_rounded,
            tooltip: 'Ver mi pedido',
            color: Brand.rojo,
            badge: cartCount > 0 ? true : null,
            badgeColor: Brand.rojo,
            count: cartCount,
            onTap: onCart,
          ),
          const SizedBox(width: 6),
        ],
        _IconAction(
          icon: state.isLogged
              ? Icons.account_circle_rounded
              : Icons.login_rounded,
          tooltip: state.isLogged
              ? 'Mi cuenta (${state.user?.nombre ?? ''})'
              : 'Iniciar sesión',
          color: state.isLogged ? Brand.azul : Brand.rojo,
          badge: state.isLogged ? true : null,
          badgeColor: Brand.verdeOscuro,
          onTap: onCuenta,
        ),
        const SizedBox(width: 6),
        _IconAction(
          icon: state.isLogged && state.isStaff
              ? Icons.admin_panel_settings_rounded
              : Icons.lock_rounded,
          tooltip: state.isStaff ? 'Panel del local' : 'Acceso del local',
          color: state.isStaff ? Brand.morado : Brand.textoSuave,
          onTap: onAdmin,
        ),
      ],
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final bool? badge;
  final Color? badgeColor;
  final int? count;
  final VoidCallback onTap;

  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.badge,
    this.badgeColor,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Brand.borde),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(icon, color: color, size: 24),
              ),
            ),
          ),
          if (badge == true)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeColor ?? Brand.rojo,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Brand.crema, width: 2),
                ),
                child: Text(
                  count != null ? '$count' : '',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// HERO
// ============================================================
class _Hero extends StatelessWidget {
  final VoidCallback onVerMenu;
  final VoidCallback onComoPedir;
  final VoidCallback onPedir;
  final VoidCallback onCuenta;
  const _Hero({
    required this.onVerMenu,
    required this.onComoPedir,
    required this.onPedir,
    required this.onCuenta,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final negocio = state.menu?.negocio;
    final abierto = isOpenNow();

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 800;
        final texto = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Brand.amarillo.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_fire_department_rounded,
                      size: 16, color: Brand.naranja),
                  SizedBox(width: 5),
                  Text('PIZZAS ARTESANALES · 40 CM',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: Brand.texto)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text.rich(
              TextSpan(
                style: TextStyle(
                    fontSize: 42,
                    height: 1.02,
                    fontWeight: FontWeight.w900,
                    color: Brand.texto,
                    letterSpacing: -1.2),
                children: [
                  TextSpan(text: 'Forno\n'),
                  TextSpan(
                      text: 'Urbano',
                      style: TextStyle(color: Brand.rojo)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Masa artesanal, ingredientes frescos y el sabor de siempre. Pide tu pizza para delivery por motito o recojo en el local.',
              style: TextStyle(
                  fontSize: wide ? 16 : 14.5,
                  height: 1.45,
                  color: Brand.textoSuave),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: onVerMenu,
                  icon: const Icon(Icons.restaurant_menu_rounded),
                  label: const Text('Ver el menú'),
                ),
                OutlinedButton.icon(
                  onPressed: onComoPedir,
                  icon: const Icon(Icons.help_center_rounded),
                  label: const Text('Cómo pedir'),
                ),
                if (state.isLogged) ...[
                  TextButton.icon(
                    onPressed: onPedir,
                    icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                    label: const Text('Mi pedido'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onCuenta,
                    icon: const Icon(Icons.account_circle_rounded, size: 18),
                    label: const Text('Mi cuenta'),
                  ),
                ] else
                  FilledButton.tonalIcon(
                    onPressed: onCuenta,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Iniciar sesión'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (state.isLogged)
                  StatusBadge(
                    label: 'Hola, ${state.user?.nombre ?? ''}',
                    color: Brand.morado,
                    icon: Icons.person_rounded,
                  ),
                StatusBadge(
                  label: abierto ? 'Abierto ahora' : 'Cerrado ahora',
                  color: abierto ? Brand.verdeOscuro : Brand.rojo,
                  icon: abierto
                      ? Icons.storefront_rounded
                      : Icons.nights_stay_rounded,
                ),
                StatusBadge(
                  label: 'Delivery y recojo',
                  color: Brand.naranja,
                  icon: Icons.delivery_dining_rounded,
                ),
                StatusBadge(
                  label: 'Pago con QR',
                  color: Brand.azul,
                  icon: Icons.qr_code_2_rounded,
                ),
              ],
            ),
          ],
        );

        final imagen = Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: wide ? 4 / 3.4 : 16 / 10,
                child: Image.asset(
                  'assets/pizzas/hero.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Brand.crema2,
                    child: const Icon(Icons.local_pizza_rounded,
                        size: 70, color: Brand.amarillo),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              top: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_pizza_rounded,
                        color: Brand.rojo, size: 18),
                    SizedBox(width: 6),
                    Text('Familiar · 40 cm',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: Brand.texto)),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Brand.carbon.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Desde',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                    Text(
                      formatBs(_precioDesde(context), negocio?.moneda ?? 'Bs'),
                      style: const TextStyle(
                          color: Brand.amarillo,
                          fontWeight: FontWeight.w900,
                          fontSize: 17),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 5, child: texto),
              const SizedBox(width: 26),
              Expanded(flex: 5, child: imagen),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [texto, const SizedBox(height: 18), imagen],
        );
      },
    );
  }

  int _precioDesde(BuildContext context) {
    final ps = AppScope.of(context).pizzas;
    if (ps.isEmpty) return 0;
    return ps.map((p) => p.precio).reduce((a, b) => a < b ? a : b);
  }
}

// ============================================================
// FRANJA DE INFORMACIÓN
// ============================================================
class _InfoStrip extends StatelessWidget {
  final Negocio? negocio;
  const _InfoStrip({required this.negocio});

  @override
  Widget build(BuildContext context) {
    if (negocio == null) return const SizedBox.shrink();
    final n = negocio!;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 820 ? 3 : 1;
        final items = [
          _InfoCard(
            icon: Icons.location_on_rounded,
            color: Brand.rojo,
            titulo: 'Dónde estamos',
            texto: n.direccion,
            onTap: () => openMapa(n.direccion),
            accion: 'Ver en el mapa',
          ),
          _InfoCard(
            icon: Icons.schedule_rounded,
            color: Brand.amarillo,
            titulo: 'Horario',
            texto: n.horario,
          ),
          _InfoCard(
            icon: Icons.chat_rounded,
            color: Brand.verdeOscuro,
            titulo: 'WhatsApp',
            texto: n.whatsappVisible,
            onTap: () =>
                openWhatsapp(n.whatsapp, 'Hola Forno Urbano, quiero hacer un pedido.'),
            accion: 'Escribir',
          ),
        ];
        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final it in items) ...[it, const SizedBox(height: 8)],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: items[i]),
            ],
          ],
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String titulo;
  final String texto;
  final VoidCallback? onTap;
  final String? accion;
  const _InfoCard({
    required this.icon,
    required this.color,
    required this.titulo,
    required this.texto,
    this.onTap,
    this.accion,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Brand.borde),
          ),
          child: Row(
            children: [
              BrandIcon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Brand.textoSuave)),
                    const SizedBox(height: 2),
                    Text(texto,
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Brand.texto)),
                  ],
                ),
              ),
              if (accion != null)
                Icon(Icons.chevron_right_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PROMO SLICE
// ============================================================
class _PromoCard extends StatelessWidget {
  final Promocion promo;
  const _PromoCard({required this.promo});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final moneda = state.menu?.negocio.moneda ?? 'Bs';
    final qty = state.qtyOf(promo.id);
    final existe = state.productById(promo.id) != null;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Brand.rojoOscuro, Brand.rojo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33C62828), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 620;
          final img = ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: ProductImage('assets/pizzas/atrevida.jpg',
                width: wide ? 170 : double.infinity,
                height: wide ? 140 : 150),
          );
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      color: Brand.amarillo, size: 18),
                  const SizedBox(width: 5),
                  Text(promo.llamado.toUpperCase(),
                      style: const TextStyle(
                          color: Brand.amarillo,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7)),
                ],
              ),
              const SizedBox(height: 4),
              Text(promo.nombre,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(promo.descripcion,
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(formatBs(promo.precio, moneda),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900)),
                  if (!existe)
                    const SizedBox.shrink()
                  else if (!state.isLogged)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Brand.amarillo,
                        foregroundColor: Brand.carbon,
                      ),
                      onPressed: () => showDialog<bool>(
                        context: context,
                        builder: (_) => const AuthDialog(),
                      ),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Inicia sesión para pedir'),
                    )
                  else if (qty == 0)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Brand.amarillo,
                        foregroundColor: Brand.carbon,
                      ),
                      onPressed: () {
                        state.addToCart(promo.id);
                        showToast(context,
                            '${promo.nombre} agregado al carrito.');
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Agregar al carrito'),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: QtyStepper(
                        value: qty,
                        color: Brand.rojo,
                        onMinus: () => state.setQty(promo.id, qty - 1),
                        onPlus: () => state.setQty(promo.id, qty + 1),
                      ),
                    ),
                ],
              ),
            ],
          );
          if (wide) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  img,
                  const SizedBox(width: 16),
                  Expanded(child: info),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [img, const SizedBox(height: 12), info],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// SECCIÓN MENÚ
// ============================================================
class _MenuSection extends StatelessWidget {
  final List<Producto> pizzas;
  final String moneda;
  const _MenuSection({super.key, required this.pizzas, required this.moneda});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const BrandIcon(Icons.restaurant_menu_rounded, color: Brand.rojo),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nuestro menú',
                      style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: Brand.texto,
                          letterSpacing: -0.4)),
                  Text('Pizzas familiares de 40 cm, recién horneadas.',
                      style: TextStyle(color: Brand.textoSuave, fontSize: 13.5)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 960
                ? 3
                : c.maxWidth >= 600
                    ? 2
                    : 1;
            const spacing = 14.0;
            final cardW = (c.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: pizzas
                  .map((p) => SizedBox(
                        width: cardW,
                        child: _PizzaCard(pizza: p, moneda: moneda),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _PizzaCard extends StatelessWidget {
  final Producto pizza;
  final String moneda;
  const _PizzaCard({required this.pizza, required this.moneda});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final qty = state.qtyOf(pizza.id);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Brand.borde),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: ProductImage(pizza.imagen),
              ),
              if (pizza.destacado)
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: Brand.amarillo,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded,
                            size: 14, color: Brand.carbon),
                        SizedBox(width: 3),
                        Text('Más pedida',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: Brand.carbon)),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Brand.carbon.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(formatBs(pizza.precio, moneda),
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(pizza.nombre,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Brand.texto)),
                const SizedBox(height: 4),
                Text(
                  pizza.ingredientes.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Brand.textoSuave, fontSize: 12.5, height: 1.3),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(formatBs(pizza.precio, moneda),
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Brand.rojo)),
                    ),
                    if (!state.isLogged)
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.rojo.withValues(alpha: 0.10),
                          foregroundColor: Brand.rojo,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        onPressed: () => showDialog<bool>(
                          context: context,
                          builder: (_) => const AuthDialog(),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Iniciar sesión'),
                      )
                    else if (qty == 0)
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.rojo.withValues(alpha: 0.10),
                          foregroundColor: Brand.rojo,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                        onPressed: () {
                          state.addToCart(pizza.id);
                          showToast(context, '${pizza.nombre} agregada.');
                        },
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('Agregar'),
                      )
                    else
                      QtyStepper(
                        value: qty,
                        onMinus: () => state.setQty(pizza.id, qty - 1),
                        onPlus: () => state.setQty(pizza.id, qty + 1),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CÓMO PEDIR
// ============================================================
class _HowToSection extends StatelessWidget {
  final VoidCallback onVerMas;
  const _HowToSection({required this.onVerMas});

  @override
  Widget build(BuildContext context) {
    final pasos = [
      (
        Icons.local_pizza_rounded,
        Brand.rojo,
        'Elige tu pizza',
        'Pizzas familiares de 40 cm o un slice. Agrégalos al carrito.'
      ),
      (
        Icons.account_circle_rounded,
        Brand.morado,
        'Inicia sesión y elige entrega',
        'Entra a tu cuenta y elige delivery por motito o recojo en el local.'
      ),
      (
        Icons.qr_code_2_rounded,
        Brand.azul,
        'Paga con QR',
        'Escanea el QR y sube la foto de tu comprobante.'
      ),
      (
        Icons.verified_rounded,
        Brand.verdeOscuro,
        'Confirmamos tu pago',
        'El local revisa tu comprobante y sigue tu pedido en tiempo real.'
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const BrandIcon(Icons.help_center_rounded, color: Brand.azul),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('¿Cómo pedir?',
                  style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: Brand.texto,
                      letterSpacing: -0.4)),
            ),
            TextButton.icon(
              onPressed: onVerMas,
              icon: const Icon(Icons.info_outline_rounded, size: 18),
              label: const Text('Ver más'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900
                ? 4
                : c.maxWidth >= 560
                    ? 2
                    : 1;
            const spacing = 12.0;
            final w = (c.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: List.generate(pasos.length, (i) {
                final p = pasos[i];
                return SizedBox(
                  width: w,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Brand.borde),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            BrandIcon(p.$1, color: p.$2, size: 22, padding: 9),
                            Positioned(
                              right: -4,
                              top: -4,
                              child: Container(
                                width: 19,
                                height: 19,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.$2,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                                child: Text('${i + 1}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.$3,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                      color: Brand.texto)),
                              const SizedBox(height: 3),
                              Text(p.$4,
                                  style: const TextStyle(
                                      color: Brand.textoSuave,
                                      fontSize: 12.5,
                                      height: 1.35)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// PIE
// ============================================================
class _Footer extends StatelessWidget {
  final Negocio? negocio;
  final VoidCallback onAdmin;
  final VoidCallback onAccount;
  const _Footer({
    required this.negocio,
    required this.onAdmin,
    required this.onAccount,
  });

  @override
  Widget build(BuildContext context) {
    final n = negocio;
    final state = AppScope.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Brand.carbon,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandIcon(Icons.local_pizza_rounded,
                  color: Brand.amarillo, size: 22, padding: 9),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Forno Urbano',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900)),
              ),
              if (n != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: Brand.verde, foregroundColor: Colors.white),
                  onPressed: () => openWhatsapp(n.whatsapp,
                      'Hola Forno Urbano, quiero hacer un pedido.'),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('WhatsApp'),
                ),
            ],
          ),
          if (n != null) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_rounded,
                    color: Brand.amarillo, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(n.direccion,
                      style: const TextStyle(color: Colors.white70)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    color: Brand.amarillo, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(n.horario,
                      style: const TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Pizzas artesanales · Sucre, Bolivia',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
              Wrap(
                spacing: 2,
                children: [
                  TextButton.icon(
                    style:
                        TextButton.styleFrom(foregroundColor: Brand.azul),
                    onPressed: onAccount,
                    icon: Icon(
                        state.isLogged
                            ? Icons.account_circle_rounded
                            : Icons.login_rounded,
                        size: 15),
                    label: Text(
                        state.isLogged ? 'Mi cuenta' : 'Iniciar sesión',
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                  TextButton.icon(
                    style:
                        TextButton.styleFrom(foregroundColor: Brand.amarillo),
                    onPressed: onAdmin,
                    icon: const Icon(Icons.lock_rounded, size: 15),
                    label: const Text('Panel del local',
                        style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
