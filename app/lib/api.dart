import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'models.dart';

/// URL del Worker Rust. Se puede cambiar al compilar con:
/// flutter build ... --dart-define=API_BASE=https://otra-url
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://forno-urbano-api.guttural-engineer.workers.dev',
);

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class Api {
  static Uri _uri(String path) => Uri.parse('$kApiBase$path');

  static Map<String, String> _headers({String? token, bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> data = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        data['error'] as String? ?? 'Error del servidor (${res.statusCode}).',
        res.statusCode,
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> _get(String path, {String? token}) async {
    try {
      final res = await http
          .get(_uri(path), headers: _headers(token: token))
          .timeout(const Duration(seconds: 20));
      return _decode(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    try {
      final headers = _headers(token: token, json: body != null);
      final uri = _uri(path);
      final encoded = body != null ? jsonEncode(body) : null;
      late http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PATCH':
          res = await http
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 20));
          break;
        default:
          res = await http.get(uri, headers: headers);
      }
      return _decode(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  static Future<Uint8List> _getBytes(String path, {String? token}) async {
    try {
      final res = await http
          .get(_uri(path), headers: _headers(token: token))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        String msg = 'No se pudo cargar la imagen.';
        try {
          final d = jsonDecode(res.body);
          if (d is Map && d['error'] is String) msg = d['error'];
        } catch (_) {}
        throw ApiException(msg, res.statusCode);
      }
      return res.bodyBytes;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  // ---------- Público ----------
  static Future<MenuData> getMenu() async =>
      MenuData.fromJson(await _get('/api/menu'));

  static Future<ConfigData> getConfig() async =>
      ConfigData.fromJson(await _get('/api/config'));

  static Future<Uint8List> getQr() =>
      _getBytes('/api/qr?t=${DateTime.now().millisecondsSinceEpoch}');

  static Future<Pedido> createOrder({
    required String token,
    required List<Map<String, dynamic>> items,
    required String nombre,
    required String telefono,
    required String metodo,
    String? direccion,
    String? notas,
  }) async {
    final data = await _send('POST', '/api/orders', token: token, body: {
      'items': items,
      'nombre': nombre,
      'telefono': telefono,
      'metodo': metodo,
      if (direccion != null && direccion.trim().isNotEmpty)
        'direccion': direccion.trim(),
      if (notas != null && notas.trim().isNotEmpty) 'notas': notas.trim(),
    });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<Pedido> getOrder(String codigo, String token) async {
    final data = await _get('/api/orders/${Uri.encodeComponent(codigo)}',
        token: token);
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<List<Pedido>> myOrders(String token) async {
    final data = await _get('/api/mis-pedidos', token: token);
    return ((data['pedidos'] as List?) ?? const [])
        .map((e) => Pedido.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Pedido> uploadProof(
      String codigo, String dataUrl, String token) async {
    final data = await _send(
      'POST',
      '/api/orders/${Uri.encodeComponent(codigo)}/comprobante',
      token: token,
      body: {'imagen': dataUrl},
    );
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  // ---------- Auth ----------
  static Future<({String token, Usuario usuario})> login(
      String usuario, String password) async {
    final data = await _send('POST', '/api/auth/login',
        body: {'usuario': usuario, 'password': password});
    return (
      token: data['token'] as String? ?? '',
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
    );
  }

  static Future<({String token, Usuario usuario})> register({
    required String nombre,
    required String usuario,
    required String password,
    String? telefono,
  }) async {
    final data = await _send('POST', '/api/auth/register', body: {
      'nombre': nombre,
      'usuario': usuario,
      'password': password,
      if (telefono != null && telefono.trim().isNotEmpty)
        'telefono': telefono.trim(),
    });
    return (
      token: data['token'] as String? ?? '',
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
    );
  }

  static Future<Usuario> updateProfile(
    String token, {
    String? nombre,
    String? telefono,
    String? password,
  }) async {
    final data = await _send('PATCH', '/api/auth/me', token: token, body: {
      if (nombre != null) 'nombre': nombre,
      if (telefono != null) 'telefono': telefono,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<({Usuario usuario, List<Accion> acciones})> me(
      String token) async {
    final data = await _get('/api/auth/me', token: token);
    return (
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
      acciones: ((data['acciones'] as List?) ?? const [])
          .map((e) => Accion.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  // ---------- Admin ----------
  static Future<List<Pedido>> adminOrders(String token) async {
    final data = await _get('/api/admin/orders', token: token);
    return ((data['pedidos'] as List?) ?? const [])
        .map((e) => Pedido.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Pedido> patchOrder(String token, String codigo,
      {String? estado,
      String? pagoEstado,
      String? nombre,
      String? telefono,
      String? direccion,
      String? notas}) async {
    final data = await _send('PATCH',
        '/api/admin/orders/${Uri.encodeComponent(codigo)}', token: token, body: {
      if (estado != null) 'estado': estado,
      if (pagoEstado != null) 'pago_estado': pagoEstado,
      if (nombre != null) 'nombre': nombre,
      if (telefono != null) 'telefono': telefono,
      if (direccion != null) 'direccion': direccion,
      if (notas != null) 'notas': notas,
    });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteOrder(String token, String codigo) async {
    await _send('DELETE',
        '/api/admin/orders/${Uri.encodeComponent(codigo)}', token: token);
  }

  static Future<Uint8List> adminProof(String token, String codigo) =>
      _getBytes('/api/admin/orders/${Uri.encodeComponent(codigo)}/comprobante',
          token: token);

  static Future<void> adminUploadQr(String token, String dataUrl) async {
    await _send('POST', '/api/admin/qr',
        token: token, body: {'imagen': dataUrl});
  }

  static Future<void> adminDeleteQr(String token) async {
    await _send('DELETE', '/api/admin/qr', token: token);
  }

  // ---------- Admin: productos ----------
  static Future<Producto> adminCreateProduct(
    String token, {
    required String nombre,
    required String categoria,
    required List<String> ingredientes,
    required int precio,
    required bool destacado,
    String? imagen,
  }) async {
    final data =
        await _send('POST', '/api/admin/products', token: token, body: {
      'nombre': nombre,
      'categoria': categoria,
      'ingredientes': ingredientes,
      'precio': precio,
      'destacado': destacado,
      if (imagen != null && imagen.trim().isNotEmpty) 'imagen': imagen.trim(),
    });
    return Producto.fromJson(
        (data['producto'] as Map).cast<String, dynamic>());
  }

  static Future<Producto> adminUpdateProduct(
    String token,
    String id, {
    String? nombre,
    String? categoria,
    List<String>? ingredientes,
    int? precio,
    bool? destacado,
    String? imagen,
  }) async {
    final data = await _send(
        'PATCH', '/api/admin/products/${Uri.encodeComponent(id)}',
        token: token,
        body: {
          if (nombre != null) 'nombre': nombre,
          if (categoria != null) 'categoria': categoria,
          if (ingredientes != null) 'ingredientes': ingredientes,
          if (precio != null) 'precio': precio,
          if (destacado != null) 'destacado': destacado,
          if (imagen != null && imagen.trim().isNotEmpty) 'imagen': imagen.trim(),
        });
    return Producto.fromJson(
        (data['producto'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteProduct(String token, String id) async {
    await _send('DELETE', '/api/admin/products/${Uri.encodeComponent(id)}',
        token: token);
  }

  static Future<String> adminSaveSettings(String token, String pagoNota) async {
    final data = await _send('PUT', '/api/admin/settings',
        token: token, body: {'pago_nota': pagoNota});
    return data['pago_nota'] as String? ?? pagoNota;
  }

  static Future<({List<Usuario> usuarios, List<Accion> acciones})>
      adminUsers(String token) async {
    final data = await _get('/api/admin/users', token: token);
    return (
      usuarios: ((data['usuarios'] as List?) ?? const [])
          .map((e) => Usuario.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      acciones: ((data['acciones'] as List?) ?? const [])
          .map((e) => Accion.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  static Future<Usuario> adminCreateUser(
    String token, {
    required String nombre,
    required String usuario,
    required String password,
    required List<String> permisos,
    String rol = 'empleado',
    String? telefono,
  }) async {
    final data = await _send('POST', '/api/admin/users', token: token, body: {
      'nombre': nombre,
      'usuario': usuario,
      'password': password,
      'permisos': permisos,
      'rol': rol,
      if (telefono != null && telefono.trim().isNotEmpty)
        'telefono': telefono.trim(),
    });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<Usuario> adminUpdateUser(
    String token,
    int id, {
    String? nombre,
    String? password,
    List<String>? permisos,
    bool? activo,
    String? telefono,
  }) async {
    final data = await _send('PATCH', '/api/admin/users/$id',
        token: token,
        body: {
          if (nombre != null) 'nombre': nombre,
          if (password != null && password.isNotEmpty) 'password': password,
          if (permisos != null) 'permisos': permisos,
          if (activo != null) 'activo': activo,
          if (telefono != null) 'telefono': telefono,
        });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteUser(String token, int id) async {
    await _send('DELETE', '/api/admin/users/$id', token: token);
  }
}
