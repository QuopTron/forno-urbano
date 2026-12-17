import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  MenuData? menu;
  ConfigData config = const ConfigData(qrDisponible: false, pagoNota: '');
  bool loading = true;
  String? loadError;

  final Map<String, int> cart = {};
  Pedido? activeOrder;

  String? token;
  Usuario? user;
  List<Accion> acciones = [];

  bool get isLogged => user != null;
  bool get isOwner => user?.esDueno == true;
  bool get isCliente => user?.esCliente == true;
  bool get isStaff => user != null && !isCliente;
  bool can(String accion) => isOwner || acciones.any((a) => a.id == accion);

  List<Producto> get pizzas =>
      (menu?.productos ?? const []).where((p) => p.categoria != 'slice').toList();

  Producto? productById(String id) {
    for (final p in menu?.productos ?? const <Producto>[]) {
      if (p.id == id) return p;
    }
    return null;
  }

  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  int get cartTotal {
    var total = 0;
    cart.forEach((id, qty) {
      final p = productById(id);
      if (p != null) total += p.precio * qty;
    });
    return total;
  }

  int qtyOf(String id) => cart[id] ?? 0;

  Future<void> init() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartRaw = prefs.getString('forno_cart');
      if (cartRaw != null) {
        try {
          final decoded = jsonDecode(cartRaw);
          if (decoded is Map) {
            cart
              ..clear()
              ..addAll(decoded.map((k, v) => MapEntry(k.toString(), (v as num).toInt())));
          }
        } catch (_) {}
      }
      final code = prefs.getString('forno_active_order');
      token = prefs.getString('forno_admin_token');

      final results = await Future.wait([
        Api.getMenu(),
        Api.getConfig(),
      ]);
      menu = results[0] as MenuData;
      config = results[1] as ConfigData;

      if (token != null) {
        try {
          final me = await Api.me(token!);
          user = me.usuario;
          acciones = me.acciones;
        } on ApiException catch (e) {
          if (e.status == 401 || e.status == 403) {
            token = null;
            await prefs.remove('forno_admin_token');
          }
          user = null;
          acciones = [];
        }
      }

      if (code != null && code.isNotEmpty && token != null) {
        try {
          activeOrder = await Api.getOrder(code, token!);
        } catch (_) {
          activeOrder = null;
          await prefs.remove('forno_active_order');
        }
      }
      if (token == null) {
        // Sin sesión no hay carrito ni pedido activo.
        cart.clear();
        activeOrder = null;
        await prefs.remove('forno_cart');
        await prefs.remove('forno_active_order');
      }
    } on ApiException catch (e) {
      loadError = e.message;
    } catch (_) {
      loadError = 'No se pudo cargar el menú. Revisa tu conexión.';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> reloadPublic() async {
    try {
      menu = await Api.getMenu();
      config = await Api.getConfig();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshConfig() async {
    try {
      config = await Api.getConfig();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('forno_cart', jsonEncode(cart));
  }

  void addToCart(String id, [int qty = 1]) {
    if (!isLogged) return;
    final p = productById(id);
    if (p == null) return;
    final next = ((cart[id] ?? 0) + qty).clamp(1, 50);
    cart[id] = next;
    notifyListeners();
    _saveCart();
  }

  void setQty(String id, int qty) {
    if (qty <= 0) {
      cart.remove(id);
    } else {
      cart[id] = qty.clamp(1, 50);
    }
    notifyListeners();
    _saveCart();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
    _saveCart();
  }

  List<Map<String, dynamic>> get cartItemsPayload => cart.entries
      .map((e) => {'id': e.key, 'cantidad': e.value})
      .toList();

  Future<void> setActiveOrder(Pedido? pedido) async {
    activeOrder = pedido;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (pedido == null) {
      await prefs.remove('forno_active_order');
    } else {
      await prefs.setString('forno_active_order', pedido.codigo);
    }
  }

  Future<void> updateActiveOrder(Pedido pedido) async {
    activeOrder = pedido;
    notifyListeners();
  }

  Future<void> refreshActiveOrder() async {
    final code = activeOrder?.codigo;
    final t = token;
    if (code == null || t == null) return;
    try {
      final p = await Api.getOrder(code, t);
      activeOrder = p;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> login(String usuario, String password) async {
    final res = await Api.login(usuario, password);
    final me = await Api.me(res.token);
    token = res.token;
    user = me.usuario;
    acciones = me.acciones;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('forno_admin_token', res.token);
    notifyListeners();
  }

  Future<void> register({
    required String nombre,
    required String usuario,
    required String password,
    String? telefono,
  }) async {
    final res = await Api.register(
      nombre: nombre,
      usuario: usuario,
      password: password,
      telefono: telefono,
    );
    final me = await Api.me(res.token);
    token = res.token;
    user = me.usuario;
    acciones = me.acciones;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('forno_admin_token', res.token);
    notifyListeners();
  }

  Future<void> updateProfile({
    String? nombre,
    String? telefono,
    String? password,
  }) async {
    final t = token;
    if (t == null) return;
    user = await Api.updateProfile(
      t,
      nombre: nombre,
      telefono: telefono,
      password: password,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    token = null;
    user = null;
    acciones = [];
    activeOrder = null;
    cart.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('forno_admin_token');
    await prefs.remove('forno_active_order');
    await prefs.remove('forno_cart');
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no encontrado');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no encontrado');
    return scope!.notifier!;
  }
}
