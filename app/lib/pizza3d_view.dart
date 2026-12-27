import 'package:flutter/widgets.dart';

import 'pizza3d_view_stub.dart'
    if (dart.library.js_interop) 'pizza3d_view_web.dart'
    if (dart.library.io) 'pizza3d_view_mobile.dart' as impl;

/// Visor 3D de la pizza (Three.js). Recibe el id de la pizza.
/// Con [tarjeta] en true se muestra como presentación que gira sola y sin
/// controles, para la tarjeta del menú. [porciones] en 0 deja la pizza entera;
/// de 2 a 12 la corta y anima las porciones. [aditamentos] agrega modelos 3D
/// que caen sobre la pizza.
Widget construirVisorPizza3d(
  String id, {
  bool tarjeta = false,
  int porciones = 0,
  List<String> aditamentos = const [],
}) =>
    impl.construirVisorPizza3d(
      id,
      tarjeta: tarjeta,
      porciones: porciones,
      aditamentos: aditamentos,
    );
