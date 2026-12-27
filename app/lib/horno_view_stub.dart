import 'package:flutter/widgets.dart';

/// En escritorio sin WebView no hay horno 3D: queda el fondo oscuro.
bool get horno3dDisponible => false;

Widget construirHorno() => const SizedBox.shrink();
