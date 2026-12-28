import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget visorSlice3d(String sabor) {
  if (defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    return _VisorSlice3dMovil(sabor: sabor);
  }
  return const SizedBox.shrink();
}

class _VisorSlice3dMovil extends StatefulWidget {
  final String sabor;
  const _VisorSlice3dMovil({required this.sabor});

  @override
  State<_VisorSlice3dMovil> createState() => _VisorSlice3dMovilState();
}

class _VisorSlice3dMovilState extends State<_VisorSlice3dMovil> {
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
              'window.iniciarSlice3d(${jsonEncode(widget.sabor)});',
            );
          },
        ),
      )
      ..loadFlutterAsset('assets/pizzas3d/slice.html');
  }

  @override
  void didUpdateWidget(covariant _VisorSlice3dMovil oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_lista || widget.sabor == oldWidget.sabor) return;
    _control.runJavaScript(
      'window.cambiarSaborSlice(${jsonEncode(widget.sabor)});',
    );
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _control);
}
