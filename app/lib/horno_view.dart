import 'package:flutter/widgets.dart';

import 'horno_view_stub.dart'
    if (dart.library.js_interop) 'horno_view_web.dart'
    if (dart.library.io) 'horno_view_mobile.dart' as impl;

/// Fondo minimalista del horno (Three.js) para las vistas de la app.
Widget construirHorno() => impl.construirHorno();

/// True donde Three.js puede correr: web, Android e iOS.
bool get horno3dDisponible => impl.horno3dDisponible;
