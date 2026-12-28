import 'aditamento.dart';

class Producto {
  final String id;
  final String nombre;
  final String categoria;
  final List<String> ingredientes;
  final int precio;
  final String imagen;
  final bool destacado;
  final bool revisar;

  const Producto({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.ingredientes,
    required this.precio,
    required this.imagen,
    this.destacado = false,
    this.revisar = false,
  });

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        categoria: j['categoria'] as String? ?? 'pizzas',
        ingredientes: ((j['ingredientes'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        precio: (j['precio'] as num?)?.toInt() ?? 0,
        imagen: j['imagen'] as String? ?? '',
        destacado: j['destacado'] == true,
        revisar: j['revisar'] == true,
      );
}

class Negocio {
  final String nombre;
  final String especialidad;
  final String whatsapp;
  final String whatsappVisible;
  final String direccion;
  final String horario;
  final String moneda;
  final String correo;
  final String tiktok;
  final String historia;
  final String mision;
  final String vision;
  final double? mapaLat;
  final double? mapaLng;
  final int porcionesMin;
  final int porcionesMax;
  final String deliveryModo;
  final int deliveryPrecio;
  final int deliveryPorKm;
  final int hornoMin;
  final bool motoPrecioActivo;
  final List<Aditamento> aditamentosCatalogo;

  const Negocio({
    required this.nombre,
    required this.especialidad,
    required this.whatsapp,
    required this.whatsappVisible,
    required this.direccion,
    required this.horario,
    required this.moneda,
    this.correo = '',
    this.tiktok = '',
    this.historia = '',
    this.mision = '',
    this.vision = '',
    this.mapaLat,
    this.mapaLng,
    this.porcionesMin = 6,
    this.porcionesMax = 8,
    this.deliveryModo = 'fijo',
    this.deliveryPrecio = 0,
    this.deliveryPorKm = 0,
    this.hornoMin = 4,
    this.motoPrecioActivo = true,
    this.aditamentosCatalogo = const [],
  });

  /// Aditamentos que el dueño dejó activos para el cliente.
  List<Aditamento> get aditamentos =>
      aditamentosCatalogo.where((a) => a.activo).toList();

  factory Negocio.fromJson(Map<String, dynamic> j) {
    final mapa = (j['mapa'] as Map?)?.cast<String, dynamic>();
    // Porciones: mínimo 6 (nunca menos) y máximo no menor que el mínimo.
    final min = ((j['porciones_min'] as num?)?.toInt() ?? 6).clamp(6, 12);
    final max = ((j['porciones_max'] as num?)?.toInt() ?? 8).clamp(min, 12);
    // Precio de envío: modo (fijo, promedio o por km) y tarifas.
    final modoEnvio = j['delivery_modo'] as String? ?? 'fijo';
    // Catálogo de aditamentos; si no hay lista de activos, valen todos.
    final activos = (j['aditamentos_activos'] as List?)
        ?.map((e) => e.toString())
        .toSet();
    final catalogo = ((j['aditamentos_catalogo'] as List?) ?? const [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .map((e) => Aditamento.fromJson(e,
            activo: activos == null || activos.contains(e['id'])))
        .toList();
    return Negocio(
      nombre: j['nombre'] as String? ?? 'Forno Urbano',
      especialidad: j['especialidad'] as String? ?? 'Pizzas Artesanales',
      whatsapp: j['whatsapp'] as String? ?? '59157884267',
      whatsappVisible: j['whatsapp_visible'] as String? ?? '57884267',
      direccion: j['direccion'] as String? ?? '',
      horario: j['horario'] as String? ?? '',
      moneda: j['moneda'] as String? ?? 'Bs',
      correo: j['correo'] as String? ?? '',
      tiktok: j['tiktok'] as String? ?? '',
      historia: j['historia'] as String? ?? '',
      mision: j['mision'] as String? ?? '',
      vision: j['vision'] as String? ?? '',
      mapaLat: (mapa?['lat'] as num?)?.toDouble(),
      mapaLng: (mapa?['lng'] as num?)?.toDouble(),
      porcionesMin: min,
      porcionesMax: max,
      deliveryModo: const ['fijo', 'promedio', 'por_km'].contains(modoEnvio)
          ? modoEnvio
          : 'fijo',
      deliveryPrecio: ((j['delivery_precio'] as num?)?.toInt() ?? 0).clamp(0, 200),
      deliveryPorKm: ((j['delivery_por_km'] as num?)?.toInt() ?? 0).clamp(0, 100),
      hornoMin: ((j['horno_min'] as num?)?.toInt() ?? 4).clamp(1, 20),
      motoPrecioActivo: j['moto_precio_activo'] != false,
      aditamentosCatalogo: catalogo,
    );
  }
}

class Promocion {
  final String id;
  final String nombre;
  final int precio;
  final String descripcion;
  final String llamado;

  const Promocion({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.descripcion,
    required this.llamado,
  });

  factory Promocion.fromJson(Map<String, dynamic> j) => Promocion(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        precio: (j['precio'] as num?)?.toInt() ?? 0,
        descripcion: j['descripcion'] as String? ?? '',
        llamado: j['llamado'] as String? ?? '',
      );
}

class MenuData {
  final Negocio negocio;
  final List<Promocion> promociones;
  final List<Producto> productos;

  const MenuData({
    required this.negocio,
    required this.promociones,
    required this.productos,
  });

  factory MenuData.fromJson(Map<String, dynamic> j) => MenuData(
        negocio: Negocio.fromJson(
            (j['negocio'] as Map?)?.cast<String, dynamic>() ?? const {}),
        promociones: ((j['promociones'] as List?) ?? const [])
            .map((e) => Promocion.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        productos: ((j['productos'] as List?) ?? const [])
            .map((e) => Producto.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class ConfigData {
  final bool qrDisponible;
  final String pagoNota;

  const ConfigData({required this.qrDisponible, required this.pagoNota});

  factory ConfigData.fromJson(Map<String, dynamic> j) => ConfigData(
        qrDisponible: j['qr_disponible'] == true,
        pagoNota: j['pago_nota'] as String? ?? '',
      );
}

class PedidoItem {
  final String id;
  final String nombre;
  final int precio;
  final int cantidad;
  final int subtotal;
  final int? porciones;
  final List<String> aditamentos;

  const PedidoItem({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.cantidad,
    required this.subtotal,
    this.porciones,
    this.aditamentos = const [],
  });

  /// Texto de personalización para el seguimiento y el panel: "8 porciones ·
  /// Con Carne, Choclo"; vacío si la línea no tiene nada especial.
  String get detalle => [
        if ((porciones ?? 0) > 0) '$porciones porciones',
        if (aditamentos.isNotEmpty) 'Con ${aditamentos.join(", ")}',
      ].join(' · ');

  factory PedidoItem.fromJson(Map<String, dynamic> j) => PedidoItem(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        precio: (j['precio'] as num?)?.toInt() ?? 0,
        cantidad: (j['cantidad'] as num?)?.toInt() ?? 0,
        subtotal: (j['subtotal'] as num?)?.toInt() ?? 0,
        porciones: (j['porciones'] as num?)?.toInt(),
        aditamentos: ((j['aditamentos'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class Pedido {
  final String codigo;
  final String nombre;
  final String telefono;
  final String metodo;
  final String? direccion;
  final String? notas;
  final List<PedidoItem> items;
  final int total;
  final String estado;
  final String pagoEstado;
  final String pagoMetodo;
  final int envio;
  final int? pagaCon;
  final String? recojoHora;
  final int? motoId;
  final String motoEstado;
  final int? motoPrecio;
  final bool tieneComprobante;
  final String creadoEn;

  const Pedido({
    required this.codigo,
    required this.nombre,
    required this.telefono,
    required this.metodo,
    required this.direccion,
    required this.notas,
    required this.items,
    required this.total,
    required this.estado,
    required this.pagoEstado,
    this.pagoMetodo = 'qr',
    this.envio = 0,
    this.pagaCon,
    this.recojoHora,
    this.motoId,
    this.motoEstado = '',
    this.motoPrecio,
    required this.tieneComprobante,
    required this.creadoEn,
  });

  /// True si el pedido se paga en efectivo (al recibir o al recoger).
  bool get esEfectivo => pagoMetodo == 'efectivo';

  /// Suma de los productos, sin el envío.
  int get subtotal => total - envio;

  /// Cambio que se devuelve al cliente (solo efectivo con monto mayor).
  int? get cambio {
    final monto = pagaCon;
    if (!esEfectivo || monto == null || monto <= total) return null;
    return monto - total;
  }

  factory Pedido.fromJson(Map<String, dynamic> j) => Pedido(
        codigo: j['codigo'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        telefono: j['telefono'] as String? ?? '',
        metodo: j['metodo'] as String? ?? 'delivery',
        direccion: j['direccion'] as String?,
        notas: j['notas'] as String?,
        items: ((j['items'] as List?) ?? const [])
            .map((e) => PedidoItem.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        total: (j['total'] as num?)?.toInt() ?? 0,
        estado: j['estado'] as String? ?? 'esperando_pago',
        pagoEstado: j['pago_estado'] as String? ?? 'pendiente',
        pagoMetodo: j['pago_metodo'] as String? ?? 'qr',
        envio: (j['envio'] as num?)?.toInt() ?? 0,
        pagaCon: (j['paga_con'] as num?)?.toInt(),
        recojoHora: j['recojo_hora'] as String?,
        motoId: (j['moto_id'] as num?)?.toInt(),
        motoEstado: j['moto_estado'] as String? ?? '',
        motoPrecio: (j['moto_precio'] as num?)?.toInt(),
        tieneComprobante: j['tiene_comprobante'] == true,
        creadoEn: j['creado_en'] as String? ?? '',
      );
}

class Usuario {
  final int id;
  final String nombre;
  final String usuario;
  final String rol;
  final bool esDueno;
  final bool esCliente;
  final bool esMotociclista;
  final bool esRoot;
  final String? email;
  final String? telefono;
  final String ci;
  final bool carnetSubido;
  final bool activo;
  final List<String> permisos;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.rol,
    required this.esDueno,
    this.esCliente = false,
    this.esMotociclista = false,
    this.esRoot = false,
    this.email,
    this.telefono,
    this.ci = '',
    this.carnetSubido = false,
    required this.activo,
    required this.permisos,
  });

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: (j['id'] as num?)?.toInt() ?? 0,
        nombre: j['nombre'] as String? ?? '',
        usuario: j['usuario'] as String? ?? '',
        rol: j['rol'] as String? ?? 'empleado',
        esDueno: j['es_dueno'] == true,
        esCliente: j['es_cliente'] == true || j['rol'] == 'cliente',
        esMotociclista:
            j['es_motociclista'] == true || j['rol'] == 'motociclista',
        esRoot: j['es_root'] == true || j['rol'] == 'root',
        email: j['email'] as String?,
        telefono: j['telefono'] as String?,
        ci: j['ci'] as String? ?? '',
        carnetSubido: j['carnet_subido'] == true,
        activo: j['activo'] == true,
        permisos: ((j['permisos'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class Accion {
  final String id;
  final String nombre;
  const Accion({required this.id, required this.nombre});
  factory Accion.fromJson(Map<String, dynamic> j) => Accion(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
      );
}

const estadoLabels = <String, String>{
  'esperando_pago': 'Esperando pago',
  'pago_en_revision': 'Pago en revisión',
  'por_confirmar': 'Por confirmar',
  'confirmado': 'Pago confirmado',
  'en_preparacion': 'En preparación',
  'en_camino': 'En camino',
  'listo_recojo': 'Listo para recojo',
  'entregado': 'Entregado',
  'cancelado': 'Cancelado',
};

const pagoLabels = <String, String>{
  'pendiente': 'Pago pendiente',
  'en_revision': 'Comprobante en revisión',
  'confirmado': 'Pago confirmado',
  'rechazado': 'Pago rechazado',
};
