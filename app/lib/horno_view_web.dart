import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _contadorHorno = 0;

/// Súbelo cuando cambie horno.html para saltar la caché del navegador.
const _versionHorno = '1';

/// En la web el horno es un iframe transparente que no roba toques.
bool get horno3dDisponible => true;

Widget construirHorno() => const _HornoWeb();

class _HornoWeb extends StatefulWidget {
  const _HornoWeb();

  @override
  State<_HornoWeb> createState() => _HornoWebState();
}

class _HornoWebState extends State<_HornoWeb> {
  late final String _tipoVista;

  @override
  void initState() {
    super.initState();
    _tipoVista = 'horno-${_contadorHorno++}';
    ui_web.platformViewRegistry.registerViewFactory(_tipoVista, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src = 'assets/assets/pizzas3d/horno.html?v=$_versionHorno'
        ..title = 'Horno Forno Urbano'
        ..setAttribute('allowtransparency', 'true')
        ..style.border = 'none'
        ..style.background = '#111111'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.pointerEvents = 'none';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox.expand(child: HtmlElementView(viewType: _tipoVista));
}
