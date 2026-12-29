import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'app_state.dart';
import 'auth_dialogs.dart';
import 'carrito.dart';
import 'checkout_entrega.dart';
import 'checkout_partes.dart';
import 'checkout_pago.dart';
import 'entrega_reglas.dart';
import 'models.dart';
import 'sede.dart';
import 'theme.dart';
import 'ubicacion.dart';
import 'utils.dart';
import 'widgets.dart';

// ============================================================
// CARRITO + DATOS DE ENTREGA (modal)
// ============================================================
class CartDialog extends StatefulWidget {
  const CartDialog({super.key});

  @override
  State<CartDialog> createState() => _CartDialogState();
}

class _CartDialogState extends State<CartDialog> {
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _notas = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _metodo = 'delivery';
  String _pagoMetodo = 'qr';
  final _pagaCon = TextEditingController();
  int? _ubicacionId; // null = escribir otra dirección
  double? _lat;
  double? _lng;
  int? _recojoMin; // null = lo antes posible
  bool _enviando = false;
  bool _prefijado = false;
  int _paso = 0; // 0 = pedido, 1 = entrega, 2 = pago
  List<Sede> _sedes = const [];
  int? _sedeId; // sede elegida para el recojo
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefijado) {
      _prefijado = true;
      final u = AppScope.read(context).user;
      if (u != null) {
        _nombre.text = u.nombre;
        _telefono.text = u.telefono ?? '';
      }
      // Si el cliente ya tiene ubicaciones guardadas, se elige la primera.
      final ubicaciones = AppScope.read(context).ubicaciones;
      if (ubicaciones.isNotEmpty) _marcarUbicacion(ubicaciones.first);
      _cargarSedes();
    }
  }

  /// Pide las sedes activas para el selector de recojo (silencioso si falla).
  Future<void> _cargarSedes() async {
    try {
      final lista = await Api.sedes();
      if (mounted && lista.isNotEmpty) {
        setState(() {
          _sedes = lista;
          _sedeId ??= lista.first.id;
        });
      }
    } catch (_) {}
  }

  /// Sede elegida para el recojo (la primera si no hay una marcada).
  Sede? get _sedeElegida {
    if (_sedes.isEmpty) return null;
    return _sedes.firstWhere((s) => s.id == _sedeId,
        orElse: () => _sedes.first);
  }

  /// Texto de la sede elegida; se guarda como dirección del pedido de recojo.
  String? _textoSede() {
    final s = _sedeElegida;
    if (s == null) return null;
    return s.direccion.isEmpty ? s.nombre : '${s.nombre} · ${s.direccion}';
  }

  /// Marca una ubicación guardada para el delivery (null = otra dirección).
  void _marcarUbicacion(Ubicacion? u) {
    _ubicacionId = u?.id;
    _lat = u?.lat;
    _lng = u?.lng;
    _direccion.text = u == null
        ? ''
        : (u.direccion.trim().isEmpty
            ? u.nombre
            : '${u.nombre} · ${u.direccion.trim()}');
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _direccion.dispose();
    _notas.dispose();
    _pagaCon.dispose();
    super.dispose();
  }

  Future<void> _abrirAuth() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const AuthDialog(),
    );
    if (ok == true && mounted) {
      final u = AppScope.read(context).user;
      setState(() {
        _error = null;
        if (u != null) {
          if (_nombre.text.trim().isEmpty) _nombre.text = u.nombre;
          if (_telefono.text.trim().isEmpty) {
            _telefono.text = u.telefono ?? '';
          }
        }
      });
    }
  }

  Future<void> _confirmar(AppState state) async {
    final token = state.token;
    if (token == null) {
      setState(() => _error = 'Inicia sesión para confirmar tu pedido.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final pagaCon = _pagoMetodo == 'efectivo'
        ? int.tryParse(_pagaCon.text.trim())
        : null;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final pedido = await Api.createOrder(
        token: token,
        items: state.cartItemsPayload,
        nombre: _nombre.text,
        telefono: _telefono.text,
        metodo: _metodo,
        direccion: _metodo == 'delivery' ? _direccion.text : _textoSede(),
        notas: _notas.text,
        pagoMetodo: _pagoMetodo,
        pagaCon: pagaCon,
        lat: _metodo == 'delivery' ? _lat : null,
        lng: _metodo == 'delivery' ? _lng : null,
        recojoHora: _metodo == 'recojo' ? horaRecojo(_recojoMin) : null,
      );
      state.clearCart();
      await state.setActiveOrder(pedido);
      if (mounted) Navigator.of(context).pop<Pedido>(pedido);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo crear el pedido. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final negocio = state.menu?.negocio;
    final items = state.carrito.toList();
    final subtotal = state.cartTotal;
    final envio = _metodo == 'delivery'
        ? calcularEnvio(negocio, lat: _lat, lng: _lng)
        : 0;
    final total = subtotal + envio;
    final catalogo = state.menu?.negocio.aditamentos ?? const [];
    const pasos = ['Tu pedido', 'Entrega', 'Pago'];

    // Avanza al siguiente paso. Valida los campos del paso de entrega.
    void continuar() {
      if (_paso == 1 && !_formKey.currentState!.validate()) return;
      setState(() => _paso = (_paso + 1).clamp(0, 2));
    }

    return ModalShell(
      title: 'Tu pedido',
      icon: Icons.shopping_bag_rounded,
      iconColor: Brand.rojo,
      maxWidth: 560,
      footer: items.isEmpty
          ? null
          : !state.isLogged
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Total',
                              style: TextStyle(
                                  color: Brand.textoSuave,
                                  fontWeight: FontWeight.w600)),
                        ),
                        Text(formatBs(total),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Brand.rojo)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Icon(Icons.lock_rounded, color: Brand.rojo, size: 18),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Inicia sesión o crea tu cuenta para confirmar el pedido.',
                            style: TextStyle(
                                color: Brand.texto,
                                fontWeight: FontWeight.w700,
                                fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _abrirAuth,
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Iniciar sesión o crear cuenta'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      ErrorBox(message: _error!),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text('Total',
                              style: TextStyle(
                                  color: Brand.textoSuave,
                                  fontWeight: FontWeight.w600)),
                        ),
                        Text(formatBs(total),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Brand.rojo)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (_paso > 0) ...[
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _paso--),
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: const Text('Volver'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: _paso < 2
                              ? FilledButton.icon(
                                  onPressed: continuar,
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: const Text('Continuar'),
                                )
                              : FilledButton.icon(
                                  onPressed: _enviando
                                      ? null
                                      : () => _confirmar(state),
                                  icon: _enviando
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white))
                                      : const Icon(Icons.check_circle_rounded),
                                  label: Text(_enviando
                                      ? 'Creando pedido...'
                                      : 'Confirmar pedido · ${formatBs(total)}'),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Column(
                children: [
                  const BrandIcon(Icons.shopping_bag_outlined,
                      color: Brand.textoSuave, size: 34, padding: 14),
                  const SizedBox(height: 12),
                  const Text('Tu carrito está vacío.',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: Brand.texto)),
                  const SizedBox(height: 4),
                  const Text('Agrega una pizza o un slice para empezar.',
                      style: TextStyle(color: Brand.textoSuave)),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.local_pizza_rounded),
                    label: const Text('Ver el menú'),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < pasos.length; i++) ...[
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  color: _paso >= i ? Brand.rojo : Brand.borde,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pasos[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: _paso == i
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: _paso == i
                                      ? Brand.texto
                                      : Brand.textoSuave,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < pasos.length - 1) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!state.isLogged) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Brand.azul.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Brand.azul.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_rounded, color: Brand.azul, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Para pedir necesitas una cuenta. Toca "Iniciar sesión o crear cuenta" abajo.',
                              style: TextStyle(
                                  color: Brand.texto, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_paso == 0) ...[
                    ...items.map((l) {
                      final p = state.productById(l.productoId);
                      if (p == null) return const SizedBox.shrink();
                      final precio = state.precioLinea(l);
                      final detalle = resumenLinea(l, catalogo,
                          slice: p.categoria == 'slice');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ProductImage(p.imagen,
                                  width: 56, height: 56),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.nombre,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Brand.texto)),
                                  Text(detalle,
                                      style: const TextStyle(
                                          color: Brand.textoSuave,
                                          fontSize: 11.5)),
                                  Text(
                                    '${formatBs(precio)} c/u · ${formatBs(precio * l.cantidad)}',
                                    style: const TextStyle(
                                        color: Brand.textoSuave, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            QtyStepper(
                              value: l.cantidad,
                              onMinus: () => state.cambiarCantidadLinea(
                                  l.clave, l.cantidad - 1),
                              onPlus: () => state.cambiarCantidadLinea(
                                  l.clave, l.cantidad + 1),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (_paso == 1) ...[
                    const Text('¿Cómo quieres recibir tu pedido?',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: Brand.texto)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _MetodoCard(
                            icon: Icons.delivery_dining_rounded,
                            color: Brand.naranja,
                            titulo: 'Delivery',
                            subtitulo: 'Por motito',
                            selected: _metodo == 'delivery',
                            onTap: () => setState(() => _metodo = 'delivery'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MetodoCard(
                            icon: Icons.storefront_rounded,
                            color: Brand.verdeOscuro,
                            titulo: 'Recojo',
                            subtitulo: 'En el local',
                            selected: _metodo == 'recojo',
                            onTap: () => setState(() => _metodo = 'recojo'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nombre,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Tu nombre',
                        prefixIcon:
                            Icon(Icons.person_rounded, color: Brand.rojo),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Escribe tu nombre.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _telefono,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Teléfono / WhatsApp',
                        prefixIcon: Icon(Icons.phone_rounded,
                            color: Brand.verdeOscuro),
                      ),
                      validator: (v) {
                        final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        return digits.length < 6
                            ? 'Escribe un teléfono válido.'
                            : null;
                      },
                    ),
                    if (_metodo == 'delivery') ...[
                      const SizedBox(height: 12),
                      const Text('¿A dónde te lo llevamos?',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: Brand.texto)),
                      const SizedBox(height: 8),
                      SelectorEntrega(
                        ubicaciones: state.ubicaciones,
                        ubicacionId: _ubicacionId,
                        direccion: _direccion,
                        onElegir: (u) => setState(() => _marcarUbicacion(u)),
                      ),
                      if (negocio != null) ...[
                        const SizedBox(height: 6),
                        Text('Local: ${negocio.direccion}',
                            style: const TextStyle(
                                color: Brand.textoSuave, fontSize: 12.5)),
                      ],
                    ] else ...[
                      const SizedBox(height: 12),
                      const Text('¿Para cuándo lo recoges?',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: Brand.texto)),
                      const SizedBox(height: 8),
                      ChipsRecojo(
                        seleccion: _recojoMin,
                        onCambio: (v) => setState(() => _recojoMin = v),
                      ),
                      if (_sedes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Text('¿En qué sede lo recoges?',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Brand.texto)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in _sedes)
                              ChoiceChip(
                                label: Text(s.nombre),
                                selected: s.id == _sedeElegida?.id,
                                onSelected: (_) =>
                                    setState(() => _sedeId = s.id),
                              ),
                          ],
                        ),
                      ],
                      if (_sedeElegida != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Brand.verdeOscuro.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color:
                                    Brand.verdeOscuro.withValues(alpha: 0.25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.location_on_rounded,
                                      color: Brand.verdeOscuro, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Recoges en: ${_sedeElegida!.direccion.isEmpty ? _sedeElegida!.nombre : _sedeElegida!.direccion}',
                                      style: const TextStyle(
                                          color: Brand.texto,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                              if (_sedeElegida!.horario.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4, left: 28),
                                  child: Text('Horario: ${_sedeElegida!.horario}',
                                      style: const TextStyle(
                                          color: Brand.textoSuave,
                                          fontSize: 12.5)),
                                ),
                            ],
                          ),
                        ),
                      ] else if (negocio != null) ...[
                        const SizedBox(height: 10),
                        Text('Recoges en: ${negocio.direccion}',
                            style: const TextStyle(
                                color: Brand.textoSuave, fontSize: 12.5)),
                      ],
                    ],
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _notas,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                        hintText: 'Ej: sin cebolla, tocar el timbre...',
                        prefixIcon:
                            Icon(Icons.edit_note_rounded, color: Brand.amarillo),
                      ),
                    ),
                  ],
                  if (_paso == 2) ...[
                    SelectorPago(
                      metodo: _pagoMetodo,
                      onMetodo: (m) => setState(() => _pagoMetodo = m),
                      pagaCon: _pagaCon,
                      total: total,
                      moneda: negocio?.moneda ?? 'Bs',
                    ),
                    const SizedBox(height: 14),
                    ResumenCostos(
                      subtotal: subtotal,
                      envio: envio,
                      moneda: negocio?.moneda ?? 'Bs',
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _MetodoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String titulo;
  final String subtitulo;
  final bool selected;
  final VoidCallback onTap;

  const _MetodoCard({
    required this.icon,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.10) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : Brand.borde,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            BrandIcon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Brand.texto)),
                  Text(subtitulo,
                      style: const TextStyle(
                          color: Brand.textoSuave, fontSize: 12)),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? color : Brand.borde,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PAGO CON QR + COMPROBANTE (modal)
// ============================================================
class PayDialog extends StatefulWidget {
  final Pedido pedido;
  const PayDialog({super.key, required this.pedido});

  @override
  State<PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<PayDialog> {
  late Pedido _pedido;
  Uint8List? _qr;
  bool _cargandoQr = true;
  String? _qrError;
  String? _proofDataUrl;
  Uint8List? _proofBytes;
  bool _subiendo = false;
  String? _error;
  SafeTimer? _timer;

  @override
  void initState() {
    super.initState();
    _pedido = widget.pedido;
    if (!_pedido.esEfectivo) _cargarQr();
    _timer = SafeTimer(const Duration(seconds: 7), _refrescar);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refrescar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final p = await Api.getOrder(_pedido.codigo, token);
      if (!mounted) return;
      if (p.estado != _pedido.estado || p.pagoEstado != _pedido.pagoEstado) {
        setState(() => _pedido = p);
      }
      await AppScope.read(context).updateActiveOrder(p);
    } catch (_) {}
  }

  Future<void> _cargarQr() async {
    final state = AppScope.read(context);
    if (!state.config.qrDisponible) {
      // Revisa si el dueño ya subió el QR.
      await state.refreshConfig();
      if (!mounted) return;
      if (!state.config.qrDisponible) {
        setState(() {
          _cargandoQr = false;
          _qrError = 'Aún no hay QR de pago cargado.';
        });
        return;
      }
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

  Future<void> _elegirComprobante() async {
    setState(() => _error = null);
    try {
      final dataUrl = await pickImageDataUrl();
      if (dataUrl == null || !mounted) return;
      final base64Part = dataUrl.split(',').last;
      setState(() {
        _proofDataUrl = dataUrl;
        _proofBytes = base64Decode(base64Part);
      });
    } catch (e) {
      if (mounted) {
        setState(() =>
            _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _enviarComprobante() async {
    final dataUrl = _proofDataUrl;
    if (dataUrl == null) return;
    final token = AppScope.read(context).token;
    if (token == null) {
      setState(() => _error = 'Inicia sesión para enviar tu comprobante.');
      return;
    }
    setState(() {
      _subiendo = true;
      _error = null;
    });
    try {
      final p = await Api.uploadProof(_pedido.codigo, dataUrl, token);
      if (!mounted) return;
      setState(() {
        _pedido = p;
        _proofDataUrl = null;
        _proofBytes = null;
      });
      await AppScope.read(context).updateActiveOrder(p);
      if (mounted) {
        showToast(context, 'Comprobante enviado. El local lo revisará.');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo enviar el comprobante.');
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final negocio = state.menu?.negocio;
    final pago = _pedido.pagoEstado;
    final confirmado = pago == 'confirmado';
    final enRevision = pago == 'en_revision';
    final rechazado = pago == 'rechazado';
    final efectivo = _pedido.esEfectivo;
    final cancelado = _pedido.estado == 'cancelado';
    final moneda = negocio?.moneda ?? 'Bs';

    return ModalShell(
      title: efectivo ? 'Pago en efectivo' : 'Pagar con QR',
      icon: efectivo ? Icons.payments_rounded : Icons.qr_code_2_rounded,
      iconColor: efectivo ? Brand.verdeOscuro : Brand.azul,
      maxWidth: 520,
      footer: confirmado || efectivo
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop('track'),
                    icon: const Icon(Icons.receipt_long_rounded),
                    label: const Text('Ver seguimiento'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Listo'),
                  ),
                ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Resumen del pedido
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Brand.borde),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.confirmation_number_rounded,
                        color: Brand.rojo, size: 20),
                    const SizedBox(width: 8),
                    const Text('Código: ',
                        style: TextStyle(color: Brand.textoSuave)),
                    Text(_pedido.codigo,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: Brand.texto)),
                    const Spacer(),
                    Text(formatBs(_pedido.total,
                        negocio?.moneda ?? 'Bs'),
                        style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Brand.rojo)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      _pedido.metodo == 'delivery'
                          ? Icons.delivery_dining_rounded
                          : Icons.storefront_rounded,
                      size: 18,
                      color: _pedido.metodo == 'delivery'
                          ? Brand.naranja
                          : Brand.verdeOscuro,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _pedido.metodo == 'delivery'
                          ? 'Delivery por motito'
                          : 'Recojo en el local',
                      style: const TextStyle(
                          color: Brand.texto, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    StatusBadge(
                      label: estadoLabels[_pedido.estado] ?? _pedido.estado,
                      color: estadoColor(_pedido.estado),
                      icon: estadoIcon(_pedido.estado),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (efectivo && cancelado)
            _Banner(
              color: Brand.rojo,
              icon: Icons.cancel_rounded,
              title: 'Pedido cancelado',
              message:
                  'El local canceló este pedido. Si tienes dudas, escríbenos por WhatsApp.',
            )
          else if (confirmado)
            _Banner(
              color: Brand.verdeOscuro,
              icon: Icons.verified_rounded,
              title: '¡Pago confirmado!',
              message: _pedido.estado == 'en_camino'
                  ? 'Tu pedido ya va en camino.'
                  : _pedido.estado == 'listo_recojo'
                      ? 'Tu pedido está listo para recoger.'
                      : _pedido.estado == 'entregado'
                          ? 'Pedido entregado. ¡Buen provecho!'
                          : efectivo
                              ? 'El local ya recibió tu pago en efectivo.'
                              : 'El local ya confirmó tu pago y prepara tu pedido.',
            )
          else if (enRevision)
            _Banner(
              color: Brand.azul,
              icon: Icons.hourglass_top_rounded,
              title: 'Comprobante enviado',
              message:
                  'El local está revisando tu comprobante. Esta ventana se actualiza sola cuando lo confirman.',
            )
          else if (rechazado)
            _Banner(
              color: Brand.rojo,
              icon: Icons.report_problem_rounded,
              title: 'Pago rechazado',
              message:
                  'El local no pudo confirmar tu comprobante. Sube una foto nueva o consulta por WhatsApp.',
            )
          else if (efectivo)
            _Banner(
              color: Brand.verdeOscuro,
              icon: Icons.payments_rounded,
              title: _pedido.pagaCon == null
                  ? 'Paga en efectivo el monto exacto'
                  : 'Paga en efectivo con ${formatBs(_pedido.pagaCon!, moneda)}',
              message: [
                _pedido.metodo == 'delivery'
                    ? 'Paga ${formatBs(_pedido.total, moneda)} al motociclista cuando recibas tu pedido.'
                    : 'Paga ${formatBs(_pedido.total, moneda)} cuando recojas tu pedido en el local.',
                if (_pedido.cambio != null)
                  'Tu cambio: ${formatBs(_pedido.cambio!, moneda)}.',
                if (_pedido.estado == 'por_confirmar')
                  'El local revisará tu pedido y te avisará.',
              ].join(' '),
            )
          else
            _Banner(
              color: Brand.amarillo,
              icon: Icons.qr_code_scanner_rounded,
              title: 'Escanea el QR y paga',
              message:
                  'Paga el total (${formatBs(_pedido.total, negocio?.moneda ?? 'Bs')}) con el QR y luego sube la foto de tu comprobante.',
            ),

          // QR
          if (!efectivo && !confirmado && !enRevision) ...[
            const SizedBox(height: 12),
            if (_cargandoQr)
              const LoadingBox(label: 'Cargando QR...')
            else if (_qr != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Brand.borde),
                ),
                child: Column(
                  children: [
                    BytesImage(_qr!, height: 250),
                    const SizedBox(height: 6),
                    const Text('Toca la imagen para ampliarla',
                        style:
                            TextStyle(color: Brand.textoSuave, fontSize: 12)),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Brand.amarillo.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Brand.amarillo.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    const BrandIcon(Icons.qr_code_2_rounded,
                        color: Brand.amarillo, size: 32, padding: 12),
                    const SizedBox(height: 8),
                    Text(
                      _qrError ?? 'Aún no hay QR de pago cargado.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Brand.texto),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pide el QR por WhatsApp o paga directamente en el local.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Brand.textoSuave, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: Brand.verdeOscuro),
                            onPressed: negocio == null
                                ? null
                                : () => openWhatsapp(
                                    negocio.whatsapp,
                                    'Hola, quiero pagar mi pedido ${_pedido.codigo} (${formatBs(_pedido.total)}). ¿Me pasan el QR?'),
                            icon: const Icon(Icons.chat_rounded),
                            label: const Text('Pedir QR'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: 'Reintentar',
                          onPressed: _cargarQr,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (state.config.pagoNota.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Brand.azul.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Brand.azul.withValues(alpha: 0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_rounded,
                        color: Brand.azul, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(state.config.pagoNota,
                          style: const TextStyle(color: Brand.texto)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Text('Sube tu comprobante de pago',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: Brand.texto)),
            const SizedBox(height: 4),
            const Text(
              'Foto o captura del pago realizado. El local lo revisa y confirma tu pedido.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            if (_proofBytes != null)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Brand.borde),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(_proofBytes!,
                          width: 72, height: 72, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Comprobante listo para enviar.',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Brand.texto)),
                    ),
                    TextButton(
                      onPressed: _subiendo ? null : _elegirComprobante,
                      child: const Text('Cambiar'),
                    ),
                  ],
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _elegirComprobante,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Elegir foto del comprobante'),
              ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              ErrorBox(message: _error!),
            ],
            if (_proofDataUrl != null) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _subiendo ? null : _enviarComprobante,
                icon: _subiendo
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(_subiendo
                    ? 'Enviando...'
                    : 'Enviar comprobante'),
              ),
            ],
          ],

          if (enRevision || confirmado || efectivo) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _refrescar,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualizar estado'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String message;

  const _Banner({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrandIcon(icon, color: color, size: 20, padding: 8),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: color,
                        fontSize: 15)),
                const SizedBox(height: 2),
                Text(message,
                    style: const TextStyle(color: Brand.texto, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SEGUIMIENTO DEL PEDIDO (modal)
// ============================================================
class TrackDialog extends StatefulWidget {
  final String? codigoInicial;
  const TrackDialog({super.key, this.codigoInicial});

  @override
  State<TrackDialog> createState() => _TrackDialogState();
}

class _TrackDialogState extends State<TrackDialog> {
  Pedido? _pedido;
  List<Pedido>? _pedidos;
  bool _cargando = false;
  String? _error;
  SafeTimer? _timer;

  @override
  void initState() {
    super.initState();
    final code = widget.codigoInicial ??
        AppScope.read(context).activeOrder?.codigo ??
        '';
    if (code.isNotEmpty) {
      _buscar(code);
    } else if (AppScope.read(context).isLogged) {
      _cargarMisPedidos();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _abrirAuth() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const AuthDialog(),
    );
    if (ok == true && mounted) {
      await _cargarMisPedidos();
    }
  }

  Future<void> _cargarMisPedidos() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final list = await Api.myOrders(token);
      if (!mounted) return;
      setState(() {
        _pedidos = list;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.message;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = 'No se pudieron cargar tus pedidos.';
        });
      }
    }
  }

  Future<void> _buscar(String codigo) async {
    final code = codigo.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => _error = 'Código de pedido inválido.');
      return;
    }
    final token = AppScope.read(context).token;
    if (token == null) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    _timer?.cancel();
    try {
      final p = await Api.getOrder(code, token);
      if (!mounted) return;
      setState(() {
        _pedido = p;
        _cargando = false;
      });
      await AppScope.read(context).updateActiveOrder(p);
      _timer = SafeTimer(const Duration(seconds: 8), () => _refrescar(code));
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _pedido = null;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = 'No se pudo consultar el pedido.';
        });
      }
    }
  }

  void _verPedidoLocal(Pedido p) {
    _timer?.cancel();
    setState(() {
      _pedido = p;
      _error = null;
    });
    AppScope.read(context).updateActiveOrder(p);
    _timer = SafeTimer(const Duration(seconds: 8), () => _refrescar(p.codigo));
  }

  Future<void> _volverALista() async {
    _timer?.cancel();
    setState(() {
      _pedido = null;
      _error = null;
    });
    await _cargarMisPedidos();
  }

  Future<void> _refrescar(String codigo) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final p = await Api.getOrder(codigo, token);
      if (!mounted) return;
      if (p.estado != _pedido?.estado || p.pagoEstado != _pedido?.pagoEstado) {
        setState(() => _pedido = p);
        await AppScope.read(context).updateActiveOrder(p);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final negocio = state.menu?.negocio;
    return ModalShell(
      title: 'Mis pedidos',
      icon: Icons.receipt_long_rounded,
      iconColor: Brand.amarillo,
      maxWidth: 520,
      child: !state.isLogged
          ? _gateLogin()
          : _pedido == null
              ? _listaMisPedidos(negocio?.moneda ?? 'Bs')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _volverALista,
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Mis pedidos'),
                      ),
                    ),
                    if (_error != null) ErrorBox(message: _error!),
                    ..._contenido(_pedido!, negocio?.moneda ?? 'Bs'),
                  ],
                ),
    );
  }

  Widget _gateLogin() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          const BrandIcon(Icons.lock_rounded,
              color: Brand.rojo, size: 32, padding: 12),
          const SizedBox(height: 10),
          const Text('Inicia sesión para ver tus pedidos',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Brand.texto)),
          const SizedBox(height: 6),
          const Text('Entra con tu cuenta para seguir el estado de tus pedidos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.textoSuave)),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _abrirAuth,
            icon: const Icon(Icons.login_rounded),
            label: const Text('Iniciar sesión o crear cuenta'),
          ),
        ],
      ),
    );
  }

  Widget _listaMisPedidos(String moneda) {
    final state = AppScope.of(context);
    if (_cargando && _pedidos == null) {
      return const LoadingBox(label: 'Cargando tus pedidos...');
    }
    if (_error != null && _pedidos == null) {
      return ErrorBox(message: _error!, onRetry: _cargarMisPedidos);
    }
    final list = _pedidos ?? const <Pedido>[];
    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Column(
          children: [
            const BrandIcon(Icons.inbox_rounded,
                color: Brand.textoSuave, size: 32, padding: 12),
            const SizedBox(height: 10),
            const Text('Todavía no tienes pedidos.',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Brand.texto)),
            const SizedBox(height: 4),
            const Text('Cuando hagas uno, aparecerá aquí con su estado.',
                style: TextStyle(color: Brand.textoSuave)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _cargando ? null : _cargarMisPedidos,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                  '${state.user?.nombre ?? ''} · ${list.length} pedido${list.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      color: Brand.textoSuave, fontSize: 12.5)),
            ),
            IconButton(
              tooltip: 'Actualizar',
              onPressed: _cargando ? null : _cargarMisPedidos,
              icon: const Icon(Icons.refresh_rounded, color: Brand.rojo),
            ),
          ],
        ),
        ...list.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _verPedidoLocal(p),
                child: Container(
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
                          BrandIcon(
                            p.metodo == 'delivery'
                                ? Icons.delivery_dining_rounded
                                : Icons.storefront_rounded,
                            color: p.metodo == 'delivery'
                                ? Brand.naranja
                                : Brand.verdeOscuro,
                            size: 18,
                            padding: 7,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${p.codigo} · ${formatBs(p.total, moneda)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Brand.texto),
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: Brand.textoSuave),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(
                            label: estadoLabels[p.estado] ?? p.estado,
                            color: estadoColor(p.estado),
                            icon: estadoIcon(p.estado),
                          ),
                          Text(formatFechaHora(p.creadoEn),
                              style: const TextStyle(
                                  color: Brand.textoSuave, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            )),
      ],
    );
  }

  List<Widget> _contenido(Pedido p, String moneda) {
    final pasos = p.esEfectivo
        ? (p.metodo == 'delivery'
            ? ['por_confirmar', 'confirmado', 'en_preparacion', 'en_camino', 'entregado']
            : ['por_confirmar', 'confirmado', 'en_preparacion', 'listo_recojo', 'entregado'])
        : (p.metodo == 'delivery'
            ? ['esperando_pago', 'pago_en_revision', 'confirmado', 'en_preparacion', 'en_camino', 'entregado']
            : ['esperando_pago', 'pago_en_revision', 'confirmado', 'en_preparacion', 'listo_recojo', 'entregado']);
    final cancelado = p.estado == 'cancelado';
    final idx = pasos.indexOf(p.estado);

    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Brand.borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Pedido ${p.codigo}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.8,
                          color: Brand.texto)),
                ),
                StatusBadge(
                  label: estadoLabels[p.estado] ?? p.estado,
                  color: estadoColor(p.estado),
                  icon: estadoIcon(p.estado),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InfoRow(
              icon: p.metodo == 'delivery'
                  ? Icons.delivery_dining_rounded
                  : Icons.storefront_rounded,
              color: p.metodo == 'delivery' ? Brand.naranja : Brand.verdeOscuro,
              label: p.metodo == 'delivery'
                  ? 'Delivery por motito'
                  : 'Recojo en el local',
              value: p.metodo == 'delivery'
                  ? (p.direccion ?? '')
                  : (negocioDireccion ?? ''),
            ),
            const SizedBox(height: 6),
            InfoRow(
              icon: Icons.payments_rounded,
              color: Brand.verdeOscuro,
              label: 'Total',
              value: formatBs(p.total, moneda),
            ),
            if (p.envio > 0) ...[
              const SizedBox(height: 6),
              InfoRow(
                icon: Icons.delivery_dining_rounded,
                color: Brand.naranja,
                label: 'Envío',
                value: formatBs(p.envio, moneda),
              ),
            ],
            if (p.recojoHora != null && p.recojoHora!.isNotEmpty) ...[
              const SizedBox(height: 6),
              InfoRow(
                icon: Icons.schedule_rounded,
                color: Brand.azul,
                label: 'Recojo',
                value: 'Para las ${p.recojoHora}',
              ),
            ],
            const SizedBox(height: 6),
            InfoRow(
              icon: p.esEfectivo
                  ? Icons.payments_rounded
                  : Icons.qr_code_2_rounded,
              color: p.esEfectivo ? Brand.verdeOscuro : Brand.azul,
              label: 'Pago',
              value: p.esEfectivo
                  ? (p.pagaCon == null
                      ? 'Efectivo (monto exacto)'
                      : 'Efectivo · pagas con ${formatBs(p.pagaCon!, moneda)}${p.cambio != null ? ' · cambio ${formatBs(p.cambio!, moneda)}' : ''}')
                  : 'QR',
            ),
            const SizedBox(height: 6),
            InfoRow(
              icon: Icons.verified_user_rounded,
              color: pagoColor(p.pagoEstado),
              label: pagoLabels[p.pagoEstado] ?? p.pagoEstado,
            ),
            if (p.notas != null && p.notas!.isNotEmpty) ...[
              const SizedBox(height: 6),
              InfoRow(
                icon: Icons.edit_note_rounded,
                color: Brand.amarillo,
                label: 'Notas',
                value: p.notas!,
              ),
            ],
            const Divider(height: 20),
            ...p.items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Text('${it.cantidad}x ',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Brand.rojo)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.nombre,
                                style: const TextStyle(color: Brand.texto)),
                            if (it.detalle.isNotEmpty)
                              Text(it.detalle,
                                  style: const TextStyle(
                                      color: Brand.textoSuave, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      Text(formatBs(it.subtotal, moneda),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Brand.texto)),
                    ],
                  ),
                )),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (cancelado)
        _Banner(
          color: Brand.rojo,
          icon: Icons.cancel_rounded,
          title: 'Pedido cancelado',
          message: 'Este pedido fue cancelado. Si tienes dudas, escríbenos por WhatsApp.',
        )
      else
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Brand.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Estado de tu pedido',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: Brand.texto)),
              const SizedBox(height: 10),
              ...List.generate(pasos.length, (i) {
                final e = pasos[i];
                final hecho = idx >= 0 && i <= idx;
                final actual = i == idx;
                final color = hecho ? estadoColor(e) : Brand.borde;
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: hecho
                                  ? color.withValues(alpha: 0.14)
                                  : Brand.crema,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: hecho ? color : Brand.borde,
                                  width: actual ? 2 : 1),
                            ),
                            child: Icon(
                              hecho
                                  ? (actual
                                      ? estadoIcon(e)
                                      : Icons.check_rounded)
                                  : Icons.circle_outlined,
                              size: 16,
                              color: hecho ? color : Brand.textoSuave,
                            ),
                          ),
                          if (i < pasos.length - 1)
                            Expanded(
                              child: Container(
                                width: 2,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                color: idx > i
                                    ? estadoColor(pasos[i + 1])
                                    : Brand.borde,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, top: 4),
                        child: Text(
                          e == 'listo_recojo' && p.metodo == 'recojo'
                              ? 'Listo para recoger'
                              : (estadoLabels[e] ?? e),
                          style: TextStyle(
                            fontWeight:
                                actual ? FontWeight.w900 : FontWeight.w600,
                            color: hecho ? Brand.texto : Brand.textoSuave,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      if (p.pagoEstado != 'confirmado' && p.estado != 'cancelado') ...[
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop('pay'),
          icon: Icon(p.esEfectivo
              ? Icons.payments_rounded
              : Icons.qr_code_2_rounded),
          label: Text(p.esEfectivo
              ? 'Ver pago en efectivo'
              : (p.pagoEstado == 'en_revision'
                  ? 'Ver estado del pago'
                  : 'Pagar con QR')),
        ),
      ],
    ];
  }

  String? get negocioDireccion {
    try {
      return AppScope.read(context).menu?.negocio.direccion;
    } catch (_) {
      return null;
    }
  }
}

// ============================================================
// CÓMO PEDIR (modal informativo)
// ============================================================
class HowToDialog extends StatelessWidget {
  const HowToDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final pasos = [
      (
        Icons.account_circle_rounded,
        Brand.morado,
        'Inicia sesión o crea tu cuenta',
        'Toca "Iniciar sesión" y crea tu cuenta si es tu primera vez. Así guardamos tus pedidos y puedes seguirlos cuando quieras.'
      ),
      (
        Icons.local_pizza_rounded,
        Brand.rojo,
        'Arma tu pedido',
        'Elige tus pizzas o tu slice y agrégalos al carrito.'
      ),
      (
        Icons.shopping_bag_rounded,
        Brand.naranja,
        'Elige delivery o recojo',
        'Completa tus datos. Si es delivery por motito, escribe tu dirección.'
      ),
      (
        Icons.qr_code_2_rounded,
        Brand.azul,
        'Paga con QR',
        'Te mostramos el QR. Escanéalo y sube la foto de tu comprobante.'
      ),
      (
        Icons.verified_rounded,
        Brand.verdeOscuro,
        'Confirmamos y preparamos',
        'El local revisa tu pago, lo confirma y sigue tu pedido hasta la entrega.'
      ),
    ];
    return ModalShell(
      title: 'Cómo pedir',
      icon: Icons.help_center_rounded,
      iconColor: Brand.azul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...List.generate(pasos.length, (i) {
            final p = pasos[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      BrandIcon(p.$1, color: p.$2, size: 24, padding: 10),
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.$2,
                            shape: BoxShape.circle,
                            border: Border.all(color: Brand.crema, width: 2),
                          ),
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.$3,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Brand.texto)),
                        const SizedBox(height: 2),
                        Text(p.$4,
                            style: const TextStyle(
                                color: Brand.textoSuave, fontSize: 13.5)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Brand.amarillo.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.amarillo.withValues(alpha: 0.35)),
            ),
            child: const Row(
              children: [
                Icon(Icons.payments_rounded, color: Brand.amarillo, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Solo aceptamos pago con QR. No se cobra con tarjeta.',
                    style: TextStyle(
                        color: Brand.texto, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.local_pizza_rounded),
            label: const Text('Ver el menú'),
          ),
        ],
      ),
    );
  }
}
