import 'dart:async';
import 'package:flutter/material.dart';
import 'admin_dialogs.dart';
import 'app_state.dart';
import 'boton_carrito.dart';
import 'auth_dialogs.dart';
import 'models.dart';
import 'order_dialogs.dart';
import 'portada_slides.dart';
import 'pizza3d_dialog.dart';
import 'pizza3d_view.dart';
import 'seccion_negocio.dart';
import 'slice3d_view.dart';
import 'theme.dart';
import 'utils.dart';
import 'vista_cliente.dart';
import 'vista_moto.dart';
import 'vista_root.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();
  final _scrollY = ValueNotifier<double>(0);
  final _progreso = ValueNotifier<double>(0);
  final _menuKey = GlobalKey();
  final _comoKey = GlobalKey();
  final _contactoKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_alDesplazar);
  }

  @override
  void dispose() {
    _scroll.removeListener(_alDesplazar);
    _scroll.dispose();
    _scrollY.dispose();
    _progreso.dispose();
    super.dispose();
  }

  void _alDesplazar() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    _scrollY.value = pos.pixels;
    final max = pos.maxScrollExtent;
    _progreso.value = max <= 0 ? 0 : (pos.pixels / max).clamp(0.0, 1.0);
  }

  Future<void> _abrirCarrito() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      await _abrirAcceso();
      return;
    }
    if (state.carrito.isEmpty) {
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
      await _abrirAcceso();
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

  /// Un solo acceso: usuario/correo y contraseña. El rol decide la vista.
  Future<void> _abrirAcceso() async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const AuthDialog(),
    );
    if (ok != true || !mounted) return;
    await state.refreshActiveOrder();
    if (!mounted) return;
    // Cliente, motociclista y root ya ven su propia vista al iniciar sesión.
    if (state.isCliente || state.esMotociclista || state.esRoot) {
      showToast(context, 'Sesión iniciada.');
      return;
    }
    // Dueño y empleados entran directo al panel del local.
    if (state.isStaff) {
      showToast(context, 'Entraste como ${state.user?.nombre ?? ''}.');
      await showDialog<void>(
        context: context,
        builder: (_) => const AdminDialog(),
      );
      await state.refreshActiveOrder();
    }
  }

  Future<void> _abrirCuenta() async {
    final state = AppScope.read(context);
    if (!state.isLogged) {
      await _abrirAcceso();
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
      await _abrirAcceso();
      return;
    }
    if (state.isCliente) {
      showToast(context, 'El panel es para el personal del local.');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => const AdminDialog(),
    );
    await state.refreshActiveOrder();
  }

  void _abrirComoPedir() {
    showDialog<void>(context: context, builder: (_) => const HowToDialog());
  }

  /// Baja con suavidad hasta una sección, dejando libre la barra superior.
  Future<void> _irA(GlobalKey key) async {
    final ctx = key.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null || !_scroll.hasClients) return;
    final top = box.localToGlobal(Offset.zero).dy + _scroll.offset;
    final destino =
        (top - 68).clamp(0.0, _scroll.position.maxScrollExtent);
    await _scroll.animateTo(
      destino,
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeInOutCubic,
    );
  }

  void _irAlMenu() => _irA(_menuKey);

  Future<void> _subir() async {
    if (!_scroll.hasClients) return;
    await _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // El cliente con sesión entra directo a su vista de menú.
    if (state.isLogged && state.isCliente) return const VistaCliente();
    // El motociclista entra directo a sus entregas asignadas.
    if (state.isLogged && state.esMotociclista) return const VistaMoto();
    // Root administra la plataforma: resumen, reportes y cuentas.
    if (state.isLogged && state.esRoot) return const VistaRoot();
    final negocio = state.menu?.negocio;
    final listo = !state.loading && state.menu != null;

    return Scaffold(
      floatingActionButton: listo ? _fabs(state, negocio) : null,
      body: Stack(
        children: [
          Positioned.fill(child: _cuerpo(state, negocio)),
          if (listo)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _TopBar(
                scrollY: _scrollY,
                onHome: _subir,
                onMenu: _irAlMenu,
                onComo: () => _irA(_comoKey),
                onContacto: () => _irA(_contactoKey),
                onTrack: _abrirSeguimiento,
                onCart: _abrirCarrito,
                onCuenta: _abrirCuenta,
                onAdmin: _abrirAdmin,
              ),
            ),
          // Línea de avance al hacer scroll.
          if (listo)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 3,
              child: IgnorePointer(
                child: ValueListenableBuilder<double>(
                  valueListenable: _progreso,
                  builder: (_, p, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: p,
                      heightFactor: 1,
                      child: const ColoredBox(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cuerpo(AppState state, Negocio? negocio) {
    if (state.loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(size: 96),
            SizedBox(height: 14),
            Text('Cargando Forno Urbano...',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: Brand.texto)),
          ],
        ),
      );
    }
    if (state.menu == null) {
      return Center(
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
      );
    }
    final menu = state.menu!;
    return _RevealSignal(
      y: _scrollY,
      child: SingleChildScrollView(
        controller: _scroll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PortadaSlides(
              onVerMenu: _irAlMenu,
              onComoPedir: _abrirComoPedir,
              onCuenta: _abrirCuenta,
            ),
            // Sin sesión solo se muestran los datos del negocio y el menú.
            if (!state.isLogged && negocio != null)
              SeccionNegocio(negocio: negocio),
            _MenuSection(
              key: _menuKey,
              pizzas: state.pizzas,
              promos: menu.promociones,
              scroll: _scroll,
            ),
            _HowToSection(key: _comoKey, onVerMas: _abrirComoPedir),
            _FooterSection(
              key: _contactoKey,
              negocio: negocio,
              onAdmin: _abrirAdmin,
              onAccount: _abrirCuenta,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fabs(AppState state, Negocio? negocio) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ValueListenableBuilder<double>(
          valueListenable: _scrollY,
          builder: (_, y, _) {
            final visible = y > 420;
            return IgnorePointer(
              ignoring: !visible,
              child: AnimatedScale(
                scale: visible ? 1 : 0,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FloatingActionButton.small(
                    heroTag: 'fab-arriba',
                    tooltip: 'Volver arriba',
                    backgroundColor: Colors.white,
                    foregroundColor: Brand.texto,
                    elevation: 3,
                    onPressed: _subir,
                    child: const Icon(Icons.keyboard_arrow_up_rounded),
                  ),
                ),
              ),
            );
          },
        ),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.white,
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
            label: const Text('Ver pedido'),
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
    );
  }
}

// ============================================================
// ANIMACIÓN AL HACER SCROLL (APARECER SUAVE)
// ============================================================

/// Avisa a los widgets [_Reveal] cuándo cambia la posición del scroll.
class _RevealSignal extends InheritedWidget {
  final ValueNotifier<double> y;
  const _RevealSignal({required this.y, required super.child});

  static ValueNotifier<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RevealSignal>()?.y;

  @override
  bool updateShouldNotify(_RevealSignal oldWidget) => y != oldWidget.y;
}

/// Aparece con un deslizamiento suave cuando entra en pantalla.
class _Reveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  const _Reveal({required this.child, this.delayMs = 0});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  bool _visible = false;
  double _altoPantalla = 800;
  ValueNotifier<double>? _signal;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _altoPantalla = MediaQuery.sizeOf(context).height;
    final s = _RevealSignal.maybeOf(context);
    if (!identical(s, _signal)) {
      _signal?.removeListener(_revisar);
      _signal = s;
      _signal?.addListener(_revisar);
      WidgetsBinding.instance.addPostFrameCallback((_) => _revisar());
    }
  }

  void _revisar() {
    if (_visible || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < _altoPantalla * 0.92) {
      if (widget.delayMs <= 0) {
        setState(() => _visible = true);
      } else {
        _timer ??= Timer(Duration(milliseconds: widget.delayMs), () {
          if (mounted) setState(() => _visible = true);
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _signal?.removeListener(_revisar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ============================================================
// BARRA SUPERIOR
// ============================================================
class _TopBar extends StatelessWidget {
  final ValueNotifier<double> scrollY;
  final VoidCallback onHome;
  final VoidCallback onMenu;
  final VoidCallback onComo;
  final VoidCallback onContacto;
  final VoidCallback onTrack;
  final VoidCallback onCart;
  final VoidCallback onCuenta;
  final VoidCallback onAdmin;

  const _TopBar({
    required this.scrollY,
    required this.onHome,
    required this.onMenu,
    required this.onComo,
    required this.onContacto,
    required this.onTrack,
    required this.onCart,
    required this.onCuenta,
    required this.onAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    return ValueListenableBuilder<double>(
      valueListenable: scrollY,
      builder: (context, y, _) {
        final solido = y > 90;
        final state = AppScope.of(context);
        final cartCount = state.cartCount;
        final hasOrder = state.activeOrder != null;
        final colorTexto = solido ? Brand.texto : Colors.white;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: solido ? Colors.white : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: solido ? Brand.borde : Colors.transparent,
              ),
            ),
            boxShadow: solido
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: onHome,
                        borderRadius: BorderRadius.circular(999),
                        child: Row(
                          children: [
                            const BrandLogo(size: 44),
                            if (ancho >= 470) ...[
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Forno Urbano',
                                    style: Brand.titulo(
                                      21,
                                      color: colorTexto,
                                      alto: 1.0,
                                      espaciado: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'PIZZERÍA ARTESANAL',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.6,
                                      color: solido
                                          ? Brand.textoSuave
                                          : Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (ancho >= 860) ...[
                        _NavLink(label: 'Menú', color: colorTexto, onTap: onMenu),
                        _NavLink(
                            label: 'Cómo pedir', color: colorTexto, onTap: onComo),
                        _NavLink(
                            label: 'Contacto',
                            color: colorTexto,
                            onTap: onContacto),
                        const SizedBox(width: 8),
                      ],
                      if (state.isLogged) ...[
                        _IconAction(
                          icon: Icons.receipt_long_rounded,
                          tooltip: 'Mis pedidos',
                          color: Brand.amarillo,
                          sobreOscuro: !solido,
                          badge: hasOrder ? true : null,
                          badgeColor: Brand.amarillo,
                          onTap: onTrack,
                        ),
                        const SizedBox(width: 6),
                        _IconAction(
                          icon: Icons.shopping_bag_rounded,
                          tooltip: 'Ver mi pedido',
                          color: Brand.rojo,
                          sobreOscuro: !solido,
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
                        sobreOscuro: !solido,
                        badge: state.isLogged ? true : null,
                        badgeColor: Brand.verdeOscuro,
                        onTap: onCuenta,
                      ),
                      // El acceso es uno solo: este botón abre el panel.
                      if (state.isStaff) ...[
                        const SizedBox(width: 6),
                        _IconAction(
                          icon: Icons.admin_panel_settings_rounded,
                          tooltip: 'Panel del local',
                          color: Brand.morado,
                          sobreOscuro: !solido,
                          onTap: onAdmin,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _NavLink({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      child: Text(label),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final bool sobreOscuro;
  final bool? badge;
  final Color? badgeColor;
  final int? count;
  final VoidCallback onTap;

  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.sobreOscuro = false,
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
            color: sobreOscuro
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: sobreOscuro
                    ? Colors.white.withValues(alpha: 0.28)
                    : Brand.borde,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Icon(icon,
                    color: sobreOscuro ? Colors.white : color, size: 23),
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
                  color: sobreOscuro ? Colors.white : (badgeColor ?? Brand.rojo),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: sobreOscuro ? Brand.horno : Brand.crema,
                    width: 2,
                  ),
                ),
                child: Text(
                  count != null ? '$count' : '',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: sobreOscuro ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// TÍTULO DE SECCIÓN
// ============================================================
class _SectionHead extends StatelessWidget {
  final String eyebrow;
  final String titulo;
  final String subtitulo;
  final bool claro;
  const _SectionHead({
    required this.eyebrow,
    required this.titulo,
    required this.subtitulo,
    required this.claro,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 1,
              color: claro ? Colors.white38 : Brand.borde,
            ),
            const SizedBox(width: 8),
            Text(
              eyebrow,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.4,
                color: claro ? Colors.white60 : Brand.textoSuave,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 1,
              color: claro ? Colors.white38 : Brand.borde,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: Brand.titulo(
            wide ? 40 : 31,
            peso: FontWeight.w600,
            alto: 1.1,
            espaciado: -0.6,
            color: claro ? Colors.white : Brand.texto,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            subtitulo,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: claro ? Colors.white54 : Brand.textoSuave,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SECCIÓN MENÚ (PIZARRITA OSCURA CON TARJETAS SIMPLES)
// ============================================================
class _MenuSection extends StatelessWidget {
  final List<Producto> pizzas;
  final List<Promocion> promos;
  final ScrollController scroll;
  const _MenuSection({
    super.key,
    required this.pizzas,
    required this.promos,
    required this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final promo = promos.isEmpty ? null : promos.first;
    final existePromo = promo != null && state.productById(promo.id) != null;

    return CustomPaint(
      painter: _BrickPainter(color: Colors.white.withValues(alpha: 0.028)),
      child: ColoredBox(
        color: Brand.horno,
        child: Stack(
          children: [
            // Resplandor cálido que baja del horno.
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -1.05),
                      radius: 0.95,
                      colors: [Color(0x14FFFFFF), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 56),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Reveal(
                        child: _SectionHead(
                          eyebrow: 'LA CARTA',
                          titulo: 'Nuestras Pizzas',
                          subtitulo:
                              'Familiares de 40 cm, recién horneadas. Toca una pizza para verla en 3D.',
                          claro: true,
                        ),
                      ),
                      const SizedBox(height: 26),
                      // Una fila por pizza, ancha y alternada: la pizza va de un lado
                      // y el texto del otro. En celular también se alterna.
                      Column(
                        children: [
                          for (var i = 0; i < pizzas.length; i++) ...[
                            _Reveal(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 20),
                                child: _PizzaRow(
                                  pizza: pizzas[i],
                                  indice: i,
                                  scroll: scroll,
                                ),
                              ),
                            ),
                            Container(height: 1, color: Colors.white12),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (promo != null && existePromo) ...[
                        const SizedBox(height: 4),
                        _Reveal(
                          delayMs: 80,
                          child: _PromoBanner(promo: promo),
                        ),
                      ],
                    ],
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

/// Fila de la carta: la pizza (3D o foto) de un lado y el texto del otro.
/// El lado cambia en cada fila para que la carta se lea como una revista.
/// El visor 3D se carga recién cuando la fila se acerca a la pantalla: así el
/// inicio abre rápido y no se crean siete visores a la vez.
class _PizzaRow extends StatefulWidget {
  final Producto pizza;
  final int indice;
  final ScrollController scroll;
  const _PizzaRow({
    required this.pizza,
    required this.indice,
    required this.scroll,
  });

  @override
  State<_PizzaRow> createState() => _PizzaRowState();
}

class _PizzaRowState extends State<_PizzaRow> {
  bool _cerca = false;

  @override
  void initState() {
    super.initState();
    widget.scroll.addListener(_revisar);
    WidgetsBinding.instance.addPostFrameCallback((_) => _revisar());
  }

  @override
  void dispose() {
    widget.scroll.removeListener(_revisar);
    super.dispose();
  }

  /// Enciende el 3D cuando la fila está a menos de una pantalla y media.
  void _revisar() {
    if (_cerca || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    final y = box.localToGlobal(Offset.zero).dy;
    final alto = MediaQuery.sizeOf(context).height;
    if (y < alto * 1.6) {
      setState(() => _cerca = true);
      widget.scroll.removeListener(_revisar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pizza = widget.pizza;
    final invertir = widget.indice.isOdd;
    final estado = AppScope.of(context);
    final tiene3d =
        _cerca && tieneModelo3d(pizza.id) && visor3dDisponible;
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final ancho = MediaQuery.sizeOf(context).width;
    final pc = ancho >= 760;
    final lado = pc ? 244.0 : (ancho >= 560 ? 152.0 : 118.0);
    final alinear =
        invertir ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    // Sin recuadro para el 3D: la pizza flota y no se recorta. La foto sí va
    // con esquinas redondeadas.
    final Widget contenido = tiene3d
        ? Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
                  ),
                ),
              ),
              IgnorePointer(
                child: construirVisorPizza3d(pizza.id, tarjeta: true),
              ),
            ],
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: ProductImage(pizza.imagen),
          );

    final modelo = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tiene3d ? () => abrirPizza3dZoom(context, pizza) : null,
      child: MouseRegion(
        cursor: tiene3d ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(width: lado, height: lado, child: contenido),
      ),
    );

    final precio = Text(
      formatBs(pizza.precio, moneda),
      style: Brand.titulo(pc ? 26 : 21, alto: 1.0, espaciado: -0.3),
    );

    final nombre = Text(
      pizza.nombre,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Brand.titulo(pc ? 30 : 23, alto: 1.1, espaciado: -0.4),
    );

    // El precio va junto al nombre, del lado donde empieza el texto.
    final filaPrecio = Align(
      alignment: invertir ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(child: nombre),
          const SizedBox(width: 14),
          precio,
        ],
      ),
    );

    final info = Expanded(
      child: Column(
        crossAxisAlignment: alinear,
        children: [
          filaPrecio,
          SizedBox(height: pc ? 9 : 6),
          Text(
            pizza.ingredientes.join(' · '),
            textAlign: invertir ? TextAlign.right : TextAlign.left,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white54,
              fontSize: pc ? 14 : 12.5,
              height: 1.5,
            ),
          ),
          if (tiene3d) ...[
            SizedBox(height: pc ? 10 : 6),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.view_in_ar_rounded,
                    size: 13, color: Colors.white38),
                SizedBox(width: 4),
                Text(
                  'Toca para verla en 3D',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    final gap = SizedBox(width: pc ? 44 : 16);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: invertir ? [info, gap, modelo] : [modelo, gap, info],
    );
  }
}

/// Promo de la porción: una sola foto grande que va rotando de sabor, con
/// el nombre en serif y el botón para agregarla al pedido.
class _PromoBanner extends StatefulWidget {
  final Promocion promo;
  const _PromoBanner({required this.promo});

  @override
  State<_PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<_PromoBanner> {
  /// Nombre, id del modelo 3D y foto de cada porción.
  static const _sabores = [
    ('Coqueta', 'coqueta', 'assets/pizzas/slice-coqueta.jpg'),
    ('Hawaiana', 'hawaiana', 'assets/pizzas/slice-hawaiana.jpg'),
    ('Margarita', 'margarita', 'assets/pizzas/slice-margarita.jpg'),
    ('Atrevida', 'atrevida', 'assets/pizzas/slice-atrevida.jpg'),
    ('Deliciosa', 'deliciosa', 'assets/pizzas/slice-deliciosa.jpg'),
    ('Carnívora', 'carnivora', 'assets/pizzas/slice-carnivora.jpg'),
    ('Criolla', 'criolla', 'assets/pizzas/slice-criolla.jpg'),
  ];
  late int _idx;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _idx = DateTime.now().microsecondsSinceEpoch % _sabores.length;
    // Una vuelta del 3D dura 7 s: el sabor cambia al cerrar cada vuelta.
    _timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (mounted) setState(() => _idx = (_idx + 1) % _sabores.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final promo = widget.promo;
    final estado = AppScope.of(context);
    final producto = estado.productById(promo.id);
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    if (producto == null) return const SizedBox.shrink();

    // Siempre rota una porción de los siete sabores: son fotos de slice, no
    // la pizza entera que trae el producto del menú.
    final sabor = _sabores[_idx];
    final foto = sabor.$3;
    final idSabor = sabor.$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(height: 1, color: Colors.white12),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 26),
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 560;
              final lado = wide ? 214.0 : 170.0;
              // La porción va en 3D, sin círculo ni fondo: flota como las
              // pizzas del menú. Si el equipo no tiene visor, se ve la foto.
              final imagen = SizedBox(
                width: lado,
                height: lado,
                child: visor3dDisponible
                    ? visorSlice3d(idSabor)
                    : ProductImage(foto, width: lado, height: lado),
              );

              final texto = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 14, color: Colors.white54),
                      const SizedBox(width: 6),
                      Text(
                        promo.llamado.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        promo.nombre,
                        style: Brand.titulo(
                          wide ? 34 : 26,
                          alto: 1.05,
                          espaciado: -0.6,
                        ),
                      ),
                      Text(
                        formatBs(producto.precio, moneda),
                        style: Brand.titulo(
                          wide ? 22 : 18,
                          peso: FontWeight.w400,
                          alto: 1.0,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    promo.descripcion,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text(
                        'AHORA',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: Text(
                          sabor.$1,
                          key: ValueKey(sabor.$1),
                          style: Brand.titulo(
                            18,
                            peso: FontWeight.w400,
                            estilo: FontStyle.italic,
                            color: Colors.white70,
                            alto: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  BotonCarrito(
                    producto: producto,
                    cantidad: estado.qtyOf(producto.id),
                    compacto: false,
                  ),
                ],
              );

              if (wide) {
                return Row(
                  children: [
                    imagen,
                    const SizedBox(width: 30),
                    Expanded(child: texto),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: imagen),
                  const SizedBox(height: 16),
                  texto,
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Ladrillos tenues de fondo, como la pared de un horno.
class _BrickPainter extends CustomPainter {
  final Color color;
  const _BrickPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const alto = 46.0;
    const ancho = 108.0;
    var fila = 0;
    for (double y = 0; y < size.height; y += alto) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      final desfase = fila.isEven ? 0.0 : ancho / 2;
      for (double x = -desfase; x < size.width; x += ancho) {
        canvas.drawLine(Offset(x, y), Offset(x, y + alto), paint);
      }
      fila++;
    }
  }

  @override
  bool shouldRepaint(covariant _BrickPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ============================================================
// CÓMO PEDIR
// ============================================================
class _HowToSection extends StatelessWidget {
  final VoidCallback onVerMas;
  const _HowToSection({super.key, required this.onVerMas});

  @override
  Widget build(BuildContext context) {
    final pasos = [
      (
        Icons.local_pizza_rounded,
        'Elige tu pizza',
        'Pizzas familiares de 40 cm o un slice. Agrégalos al pedido.'
      ),
      (
        Icons.delivery_dining_rounded,
        'Elige cómo recibirla',
        'Inicia sesión y elige delivery por motito o recojo en el local.'
      ),
      (
        Icons.qr_code_2_rounded,
        'Paga con QR',
        'Escanea el QR y sube la foto de tu comprobante.'
      ),
      (
        Icons.verified_rounded,
        'Confirmamos tu pago',
        'El local revisa tu comprobante y sigue tu pedido en tiempo real.'
      ),
    ];
    return ColoredBox(
      color: Brand.crema,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Reveal(
                  child: _SectionHead(
                    eyebrow: 'ASÍ DE FÁCIL',
                    titulo: '¿Cómo pedir?',
                    subtitulo: 'Del horno a tu mesa en cuatro pasos.',
                    claro: false,
                  ),
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth >= 900
                        ? 4
                        : c.maxWidth >= 560
                            ? 2
                            : 1;
                    const gap = 28.0;
                    final w = (c.maxWidth - gap * (cols - 1)) / cols;
                    return Wrap(
                      spacing: gap,
                      runSpacing: 22,
                      children: [
                        for (var i = 0; i < pasos.length; i++)
                          SizedBox(
                            width: w,
                            child: _Reveal(
                              delayMs: i * 80,
                              child: _PasoItem(
                                numero: i + 1,
                                icon: pasos[i].$1,
                                titulo: pasos[i].$2,
                                texto: pasos[i].$3,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: onVerMas,
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    label: const Text('Ver más detalles'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paso sin tarjeta: solo una línea fina arriba y el número.
class _PasoItem extends StatelessWidget {
  final int numero;
  final IconData icon;
  final String titulo;
  final String texto;
  const _PasoItem({
    required this.numero,
    required this.icon,
    required this.titulo,
    required this.texto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Brand.borde)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Brand.texto,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$numero',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Spacer(),
              Icon(icon, color: Brand.textoSuave, size: 22),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            titulo,
            style: Brand.titulo(19, color: Brand.texto, alto: 1.2),
          ),
          const SizedBox(height: 4),
          Text(
            texto,
            style: const TextStyle(
              color: Brand.textoSuave,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PIE / CONTACTO
// ============================================================
class _FooterSection extends StatelessWidget {
  final Negocio? negocio;
  final VoidCallback onAdmin;
  final VoidCallback onAccount;
  const _FooterSection({
    super.key,
    required this.negocio,
    required this.onAdmin,
    required this.onAccount,
  });

  @override
  Widget build(BuildContext context) {
    final n = negocio;
    final state = AppScope.of(context);

    final marca = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BrandLogo(size: 50),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Forno Urbano',
                    style: Brand.titulo(25, alto: 1.0, espaciado: -0.3),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'PIZZAS ARTESANALES · SUCRE, BOLIVIA',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Masa artesanal, horno de leña y el sabor de siempre.',
          style: Brand.titulo(
            15,
            peso: FontWeight.w400,
            estilo: FontStyle.italic,
            alto: 1.5,
            color: Colors.white60,
          ),
        ),
      ],
    );

    final contacto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CONTACTO',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
        const SizedBox(height: 12),
        if (n != null) ...[
          _FooterLine(
            icon: Icons.location_on_rounded,
            texto: n.direccion,
            onTap: () => openMapa(n.direccion),
          ),
          const SizedBox(height: 8),
          _FooterLine(icon: Icons.schedule_rounded, texto: n.horario),
          const SizedBox(height: 8),
          _FooterLine(
            icon: Icons.chat_rounded,
            texto: 'WhatsApp ${whatsappBonito(n.whatsappVisible)}',
            onTap: () => openWhatsapp(
                n.whatsapp, 'Hola Forno Urbano, quiero hacer un pedido.'),
          ),
          const SizedBox(height: 8),
          _FooterLine(
            icon: Icons.facebook_rounded,
            texto: 'Facebook Forno Urbano',
            onTap: openFacebook,
          ),
        ],
      ],
    );

    final acciones = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (n != null)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Brand.carbon,
            ),
            onPressed: () => openWhatsapp(
                n.whatsapp, 'Hola Forno Urbano, quiero hacer un pedido.'),
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: const Text('Escribir por WhatsApp'),
          ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 2,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: onAccount,
              icon: Icon(
                state.isLogged
                    ? Icons.account_circle_rounded
                    : Icons.login_rounded,
                size: 16,
              ),
              label: Text(
                state.isLogged ? 'Mi cuenta' : 'Iniciar sesión',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            if (state.isStaff)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: onAdmin,
                icon: const Icon(Icons.admin_panel_settings_rounded, size: 16),
                label: const Text('Panel del local',
                    style: TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ],
    );

    return ColoredBox(
      color: Brand.horno,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    if (c.maxWidth >= 820) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 4, child: marca),
                          const SizedBox(width: 28),
                          Expanded(flex: 5, child: contacto),
                          const SizedBox(width: 28),
                          Expanded(flex: 4, child: acciones),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        marca,
                        const SizedBox(height: 24),
                        contacto,
                        const SizedBox(height: 20),
                        acciones,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 26),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 14),
                const Text(
                  '© Forno Urbano · Pizzas artesanales',
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterLine extends StatelessWidget {
  final IconData icon;
  final String texto;
  final VoidCallback? onTap;
  const _FooterLine({required this.icon, required this.texto, this.onTap});

  @override
  Widget build(BuildContext context) {
    final fila = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white54, size: 17),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ),
        if (onTap != null)
          const Icon(Icons.chevron_right_rounded,
              color: Colors.white38, size: 19),
      ],
    );
    if (onTap == null) return fila;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: fila,
      ),
    );
  }
}
