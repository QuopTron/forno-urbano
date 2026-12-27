import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'aditamento.dart';
import 'api.dart';
import 'carrito.dart';
import 'models.dart';
import 'ubicacion.dart';

class AppState extends ChangeNotifier {
  MenuData? menu;
  ConfigData config = const ConfigData(qrDisponible: false, pagoNota: '');
  bool loading = true;
  String? loadError;

  /// Líneas del carrito: cada pizza guarda sus porciones y aditamentos.
  final List<LineaCarrito> carrito = [];
  Pedido? activeOrder;

  String? token;
  Usuario? user;
  List<Accion> acciones = [];
  List<Ubicacion> ubicaciones = [];

  bool get isLogged => user != null;
  bool get isOwner => user?.esDueno == true;
  bool get isCliente => user?.esCliente == true;
  bool get esEmpleado => user?.rol == 'empleado';
  bool get esMotociclista => user?.esMotociclista == true;
  bool get esRoot => user?.esRoot == true;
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

  int get cartCount => carrito.fold(0, (a, l) => a + l.cantidad);

  /// Busca un aditamento activo del negocio por su id.
  Aditamento? aditamentoPorId(String id) {
    for (final a in menu?.negocio.aditamentos ?? const <Aditamento>[]) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Precio unitario de una línea: pizza + aditamentos elegidos.
  int precioLinea(LineaCarrito l) {
    final p = productById(l.productoId);
    if (p == null) return 0;
    var total = p.precio;
    for (final id in l.aditamentos) {
      total += aditamentoPorId(id)?.precio ?? 0;
    }
    return total;
  }

  int get cartTotal =>
      carrito.fold(0, (a, l) => a + precioLinea(l) * l.cantidad);

  int qtyOf(String id) =>
      carrito.where((l) => l.productoId == id).fold(0, (a, l) => a + l.cantidad);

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
          carrito.clear();
          if (decoded is List) {
            for (final e in decoded) {
              if (e is Map) {
                carrito.add(LineaCarrito.fromJson(e.cast<String, dynamic>()));
              }
            }
          } else if (decoded is Map) {
            // Formato viejo {id: cantidad}: se convierte en líneas simples.
            decoded.forEach((k, v) => carrito.add(LineaCarrito(
                productoId: k.toString(), cantidad: (v as num).toInt())));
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
          await _traerUbicaciones();
        } on ApiException catch (e) {
          if (e.status == 401 || e.status == 403) {
            token = null;
            await prefs.remove('forno_admin_token');
          }
          user = null;
          acciones = [];
          ubicaciones = [];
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
        carrito.clear();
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
    final datos = jsonEncode(carrito.map((l) => l.toJson()).toList());
    await prefs.setString('forno_cart', datos);
  }

  /// Agrega una línea al carrito; si ya hay una igual, suma la cantidad.
  void agregarLinea(
    String productoId, {
    int porciones = 0,
    List<String> aditamentos = const [],
    int cantidad = 1,
  }) {
    if (!isLogged) return;
    final p = productById(productoId);
    if (p == null) return;
    final nueva = LineaCarrito(
      productoId: productoId,
      porciones: porciones,
      aditamentos: aditamentos,
      cantidad: cantidad.clamp(1, 50),
    );
    final i = carrito.indexWhere((l) => l.clave == nueva.clave);
    if (i >= 0) {
      carrito[i] = carrito[i]
          .copyWith(cantidad: (carrito[i].cantidad + nueva.cantidad).clamp(1, 50));
    } else {
      carrito.add(nueva);
    }
    notifyListeners();
    _saveCart();
  }

  void addToCart(String id, [int qty = 1]) =>
      agregarLinea(id, cantidad: qty);

  /// Suma o quita unidades de un producto, ajustando sus líneas del final.
  void setQty(String id, int qty) {
    var delta = qty - qtyOf(id);
    if (delta > 0) {
      final i = carrito.lastIndexWhere((l) => l.productoId == id);
      if (i < 0) {
        agregarLinea(id, cantidad: delta);
        return;
      }
      carrito[i] = carrito[i].copyWith(
          cantidad: (carrito[i].cantidad + delta).clamp(1, 50));
    } else {
      for (var i = carrito.length - 1; i >= 0 && delta < 0; i--) {
        final l = carrito[i];
        if (l.productoId != id) continue;
        final quitar = (-delta).clamp(0, l.cantidad);
        delta += quitar;
        if (quitar == l.cantidad) {
          carrito.removeAt(i);
        } else {
          carrito[i] = l.copyWith(cantidad: l.cantidad - quitar);
        }
      }
    }
    notifyListeners();
    _saveCart();
  }

  /// Cambia la cantidad de una línea concreta; 0 o menos la elimina.
  void cambiarCantidadLinea(String clave, int cantidad) {
    final i = carrito.indexWhere((l) => l.clave == clave);
    if (i < 0) return;
    if (cantidad <= 0) {
      carrito.removeAt(i);
    } else {
      carrito[i] = carrito[i].copyWith(cantidad: cantidad.clamp(1, 50));
    }
    notifyListeners();
    _saveCart();
  }

  void quitarLinea(String clave) => cambiarCantidadLinea(clave, 0);

  void clearCart() {
    carrito.clear();
    notifyListeners();
    _saveCart();
  }

  List<Map<String, dynamic>> get cartItemsPayload => [
        for (final l in carrito)
          {
            'id': l.productoId,
            'cantidad': l.cantidad,
            if (l.porciones > 0) 'porciones': l.porciones,
            if (l.aditamentos.isNotEmpty) 'aditamentos': l.aditamentos,
          },
      ];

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

  /// Trae las ubicaciones en silencio (al iniciar sesión no debe fallar).
  Future<void> _traerUbicaciones() async {
    final t = token;
    if (t == null) {
      ubicaciones = [];
      return;
    }
    try {
      ubicaciones = await Api.getUbicaciones(t);
    } catch (_) {
      ubicaciones = [];
    }
  }

  /// Recarga las ubicaciones del cliente y avisa a la interfaz.
  Future<void> cargarUbicaciones() async {
    final t = token;
    if (t == null) return;
    ubicaciones = await Api.getUbicaciones(t);
    notifyListeners();
  }

  /// Crea una ubicación nueva (el servidor limita a 3 por cliente).
  Future<Ubicacion> crearUbicacion({
    required String etiqueta,
    required String nombre,
    required String direccion,
    required double lat,
    required double lng,
  }) async {
    final t = token;
    if (t == null) throw ApiException('Falta iniciar sesión.');
    final u = await Api.crearUbicacion(
      t,
      etiqueta: etiqueta,
      nombre: nombre,
      direccion: direccion,
      lat: lat,
      lng: lng,
    );
    ubicaciones = [...ubicaciones, u];
    notifyListeners();
    return u;
  }

  /// Edita una ubicación ya guardada y reemplaza la copia local.
  Future<Ubicacion> actualizarUbicacion(
    int id, {
    required String etiqueta,
    required String nombre,
    required String direccion,
    required double lat,
    required double lng,
  }) async {
    final t = token;
    if (t == null) throw ApiException('Falta iniciar sesión.');
    final u = await Api.actualizarUbicacion(
      t,
      id,
      etiqueta: etiqueta,
      nombre: nombre,
      direccion: direccion,
      lat: lat,
      lng: lng,
    );
    ubicaciones = [
      for (final x in ubicaciones) x.id == id ? u : x,
    ];
    notifyListeners();
    return u;
  }

  /// Borra una ubicación del cliente en el servidor y en la lista local.
  Future<void> borrarUbicacion(int id) async {
    final t = token;
    if (t == null) throw ApiException('Falta iniciar sesión.');
    await Api.borrarUbicacion(t, id);
    ubicaciones = ubicaciones.where((x) => x.id != id).toList();
    notifyListeners();
  }

  Future<void> login(String usuario, String password) async {
    final res = await Api.login(usuario, password);
    final me = await Api.me(res.token);
    token = res.token;
    user = me.usuario;
    acciones = me.acciones;
    await _traerUbicaciones();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('forno_admin_token', res.token);
    notifyListeners();
  }

  /// Registra un cliente con correo y teléfono; el correo es su acceso.
  Future<void> register({
    required String nombre,
    required String email,
    required String telefono,
    required String password,
  }) async {
    final res = await Api.register(
      nombre: nombre,
      email: email,
      telefono: telefono,
      password: password,
    );
    final me = await Api.me(res.token);
    token = res.token;
    user = me.usuario;
    acciones = me.acciones;
    await _traerUbicaciones();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('forno_admin_token', res.token);
    notifyListeners();
  }

  Future<void> updateProfile({
    String? nombre,
    String? email,
    String? telefono,
    String? password,
  }) async {
    final t = token;
    if (t == null) return;
    user = await Api.updateProfile(
      t,
      nombre: nombre,
      email: email,
      telefono: telefono,
      password: password,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    token = null;
    user = null;
    acciones = [];
    ubicaciones = [];
    activeOrder = null;
    carrito.clear();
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
