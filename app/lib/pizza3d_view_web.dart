import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _contador = 0;

/// Subir cuando cambie viewer.html o sus datos para saltar la cache vieja.
const _versionVisor = '10';

Widget construirVisorPizza3d(
  String id, {
  bool tarjeta = false,
  int porciones = 0,
  List<String> aditamentos = const [],
}) =>
    _VisorPizza3dWeb(
      id: id,
      tarjeta: tarjeta,
      porciones: porciones,
      aditamentos: aditamentos,
    );

class _VisorPizza3dWeb extends StatefulWidget {
  final String id;
  final bool tarjeta;
  final int porciones;
  final List<String> aditamentos;
  const _VisorPizza3dWeb({
    required this.id,
    required this.tarjeta,
    required this.porciones,
    required this.aditamentos,
  });

  @override
  State<_VisorPizza3dWeb> createState() => _VisorPizza3dWebState();
}

class _VisorPizza3dWebState extends State<_VisorPizza3dWeb> {
  late final String _tipoVista;
  late final JSFunction _escuchar;
  web.HTMLIFrameElement? _iframe;
  Timer? _reintento;
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _tipoVista = 'pizza3d-${_contador++}';
    final inicial = widget;
    ui_web.platformViewRegistry.registerViewFactory(_tipoVista, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        // La version en la URL evita que el navegador use un visor viejo
        // guardado en cache despues de publicar cambios.
        ..src = _url(inicial)
        ..title = 'Pizza en 3D'
        ..setAttribute('allowtransparency', 'true')
        ..style.border = 'none'
        ..style.background = 'transparent'
        ..style.width = '100%'
        ..style.height = '100%';
      // En la tarjeta el toque y la rueda pasan a la app; el visor grande
      // se abre al tocar la pizza.
      if (inicial.tarjeta) iframe.style.pointerEvents = 'none';
      _iframe = iframe;
      return iframe;
    });
    // El visor avisa cuando terminó de cargar para mandarle lo elegido.
    _escuchar = ((web.Event evento) {
      final datos = (evento as web.MessageEvent).data.dartify();
      if (datos is Map && datos['tipo'] == 'pizza3d-listo') {
        if (datos['id'] == widget.id) {
          _listo = true;
          _reintento?.cancel();
        }
        _enviar();
      }
    }).toJS;
    web.window.addEventListener('message', _escuchar);
    // Si el visor no avisa que cargó, se recarga una vez: a veces el primer
    // intento queda en blanco y el segundo pinta bien.
    _reintento = Timer(const Duration(seconds: 4), () {
      if (_listo || !mounted) return;
      _iframe?.src = _url(widget);
    });
  }

  /// URL del visor con las porciones y los aditamentos elegidos.
  String _url(_VisorPizza3dWeb w) {
    final query = StringBuffer(
        'assets/assets/pizzas3d/viewer.html?v=$_versionVisor&id=${w.id}');
    if (w.tarjeta) query.write('&modo=tarjeta');
    if (w.porciones > 0) query.write('&porciones=${w.porciones}');
    if (w.aditamentos.isNotEmpty) {
      query.write('&aditamentos=${w.aditamentos.join(",")}');
    }
    return query.toString();
  }

  /// Avisa al visor sin recargar el iframe: así se ve la animación.
  void _enviar() {
    _iframe?.contentWindow?.postMessage(
      <String, Object>{
        'tipo': 'pizza3d',
        'porciones': widget.porciones,
        'aditamentos': widget.aditamentos,
      }.jsify(),
      '*'.toJS,
    );
  }

  @override
  void didUpdateWidget(covariant _VisorPizza3dWeb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.porciones != oldWidget.porciones ||
        widget.aditamentos.join(',') != oldWidget.aditamentos.join(',')) {
      _enviar();
    }
  }

  @override
  void dispose() {
    _reintento?.cancel();
    web.window.removeEventListener('message', _escuchar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _tipoVista);
}
