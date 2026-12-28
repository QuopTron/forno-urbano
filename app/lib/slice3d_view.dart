import 'package:flutter/widgets.dart';

import 'slice3d_view_stub.dart'
    if (dart.library.js_interop) 'slice3d_view_web.dart'
    if (dart.library.io) 'slice3d_view_mobile.dart' as impl;

/// Porción de pizza en 3D que gira sola sobre su centro. Recibe el id del
/// sabor (hawaiana, criolla...). Cuando el sabor cambia, la app se lo avisa y
/// el visor funde la foto nueva sin recargar.
Widget visorSlice3d(String sabor) => impl.visorSlice3d(sabor);
