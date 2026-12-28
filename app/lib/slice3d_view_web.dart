import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _contador = 0;

/// Subir cuando cambie slice.html para saltar la cache vieja.
const _versionVisor = '1';

Widget visorSlice3d(String sabor) => _VisorSlice3dWeb(sabor: sabor);

class _VisorSlice3dWeb extends StatefulWidget {
  final String sabor;
  const _VisorSlice3dWeb({required this.sabor});

  @override
  State<_VisorSlice3dWeb> createState() => _VisorSlice3dWebState();
}

class _VisorSlice3dWebState extends State<_VisorSlice3dWeb> {
  late final String _tipoVista;
  late final JSFunction _escuchar;
  web.HTMLIFrameElement? _iframe;
  Timer? _reintento;
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _tipoVista = 'slice3d-${_contador++}';
    final inicial = widget;
    ui_web.platformViewRegistry.registerViewFactory(_tipoVista, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src = _url(inicial.sabor)
        ..title = 'Porción en 3D'
        ..setAttribute('allowtransparency', 'true')
        ..style.border = 'none'
        ..style.background = 'transparent'
        ..style.width = '100%'
        ..style.height = '100%';
      // El visor gira solo; el toque pasa a la app.
      iframe.style.pointerEvents = 'none';
      _iframe = iframe;
      return iframe;
    });
    _escuchar = ((web.Event evento) {
      final datos = (evento as web.MessageEvent).data.dartify();
      if (datos is Map && datos['tipo'] == 'slice3d-listo') {
        _listo = true;
        _reintento?.cancel();
      }
    }).toJS;
    web.window.addEventListener('message', _escuchar);
    // Si el visor no avisa que cargó, se recarga una vez.
    _reintento = Timer(const Duration(seconds: 4), () {
      if (_listo || !mounted) return;
      _iframe?.src = _url(widget.sabor);
    });
  }

  String _url(String sabor) =>
      'assets/assets/pizzas3d/slice.html?v=$_versionVisor&sabor=$sabor';

  @override
  void didUpdateWidget(covariant _VisorSlice3dWeb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sabor != oldWidget.sabor) _cambiarSabor();
  }

  /// Cambia la foto del sabor sin recargar el visor.
  void _cambiarSabor() {
    _iframe?.contentWindow?.postMessage(
      <String, Object>{'tipo': 'slice3d', 'sabor': widget.sabor}.jsify(),
      '*'.toJS,
    );
  }

  @override
  void dispose() {
    _reintento?.cancel();
    web.window.removeEventListener('message', _escuchar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HtmlElementView(viewType: _tipoVista);
}
