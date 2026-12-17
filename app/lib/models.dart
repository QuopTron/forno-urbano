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

  const Negocio({
    required this.nombre,
    required this.especialidad,
    required this.whatsapp,
    required this.whatsappVisible,
    required this.direccion,
    required this.horario,
    required this.moneda,
  });

  factory Negocio.fromJson(Map<String, dynamic> j) => Negocio(
        nombre: j['nombre'] as String? ?? 'Forno Urbano',
        especialidad: j['especialidad'] as String? ?? 'Pizzas Artesanales',
        whatsapp: j['whatsapp'] as String? ?? '59157884267',
        whatsappVisible: j['whatsapp_visible'] as String? ?? '57884267',
        direccion: j['direccion'] as String? ?? '',
        horario: j['horario'] as String? ?? '',
        moneda: j['moneda'] as String? ?? 'Bs',
      );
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

  const PedidoItem({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.cantidad,
    required this.subtotal,
  });

  factory PedidoItem.fromJson(Map<String, dynamic> j) => PedidoItem(
        id: j['id'] as String? ?? '',
        nombre: j['nombre'] as String? ?? '',
        precio: (j['precio'] as num?)?.toInt() ?? 0,
        cantidad: (j['cantidad'] as num?)?.toInt() ?? 0,
        subtotal: (j['subtotal'] as num?)?.toInt() ?? 0,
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
    required this.tieneComprobante,
    required this.creadoEn,
  });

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
  final String? telefono;
  final bool activo;
  final List<String> permisos;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.rol,
    required this.esDueno,
    this.esCliente = false,
    this.telefono,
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
        telefono: j['telefono'] as String?,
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
