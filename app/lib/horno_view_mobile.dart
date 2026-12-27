import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// En el celular el horno corre dentro de un WebView transparente.
bool get horno3dDisponible =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

Widget construirHorno() {
  if (!horno3dDisponible) return const SizedBox.shrink();
  return const _HornoMovil();
}

class _HornoMovil extends StatefulWidget {
  const _HornoMovil();

  @override
  State<_HornoMovil> createState() => _HornoMovilState();
}

class _HornoMovilState extends State<_HornoMovil> {
  late final WebViewController _control;

  @override
  void initState() {
    super.initState();
    _control = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF111111))
      ..loadFlutterAsset('assets/pizzas3d/horno.html');
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: WebViewWidget(controller: _control));
}
