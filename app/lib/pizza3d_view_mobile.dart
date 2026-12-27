import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget construirVisorPizza3d(
  String id, {
  bool tarjeta = false,
  int porciones = 0,
  List<String> aditamentos = const [],
}) {
  if (defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    return _VisorPizza3dMovil(
      id: id,
      tarjeta: tarjeta,
      porciones: porciones,
      aditamentos: aditamentos,
    );
  }
  return const SizedBox.shrink();
}

class _VisorPizza3dMovil extends StatefulWidget {
  final String id;
  final bool tarjeta;
  final int porciones;
  final List<String> aditamentos;
  const _VisorPizza3dMovil({
    required this.id,
    required this.tarjeta,
    required this.porciones,
    required this.aditamentos,
  });

  @override
  State<_VisorPizza3dMovil> createState() => _VisorPizza3dMovilState();
}

class _VisorPizza3dMovilState extends State<_VisorPizza3dMovil> {
  late final WebViewController _control;
  bool _lista = false;

  @override
  void initState() {
    super.initState();
    _control = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _lista = true;
            _control.runJavaScript(
              'window.iniciarPizza3d(${jsonEncode(widget.id)}, '
              '${widget.tarjeta}, ${widget.porciones}, '
              '${jsonEncode(widget.aditamentos)});',
            );
          },
        ),
      )
      ..loadFlutterAsset('assets/pizzas3d/viewer.html');
  }

  @override
  void didUpdateWidget(covariant _VisorPizza3dMovil oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_lista) return;
    if (widget.porciones != oldWidget.porciones ||
        widget.aditamentos.join(',') != oldWidget.aditamentos.join(',')) {
      _control.runJavaScript(
        'window.actualizarPizza3d(${widget.porciones}, '
        '${jsonEncode(widget.aditamentos)});',
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      WebViewWidget(controller: _control);
}
