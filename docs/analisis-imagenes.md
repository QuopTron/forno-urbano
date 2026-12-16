# Forno Urbano - Análisis de imágenes

## Datos del negocio (texto, no imagen)

- Nombre: Forno Urbano
- Tipo: Pizzería artesanal / Pizzería
- Lema: Pizzas Artesanales
- WhatsApp: 57884267 (cuenta de empresa con QR)
- Dirección: Av. Germán Mendoza esq. Destacamento 317
- Horario: jueves a domingo, desde las 18:30
- Delivery: sí ("Llegará calientita a tu mesa, envío mediante delivery")
- Tamaño: familiar, 40 cm de diámetro ("La pizza perfecta para compartir")
- Promoción: Slice de pizza a Bs 10 ("¡El sabor de siempre, en un solo slice!")
- Mensaje de delivery: "¡Quédate en tu casa!"

## Menú (cruce de imagen 1 y imagen 5)

| # | Pizza | Ingredientes | Precio img 1 | Precio img 5 |
|---|-------|--------------|--------------|--------------|
| 1 | Coqueta de Jamón | Jamón y queso | 70 Bs | 70 Bs |
| 2 | Hawaiana | Jamón y piña | 75 Bs | — (no aparece) |
| 3 | Margarita | Jamón, tomate cherry y albahaca | 75 Bs | — (no aparece) |
| 4 | Atrevida de Pepperoni | Pepperoni y queso (img 5) | 80 Bs | 75 Bs |
| 5 | Deliciosa con Tocino | Tocino, choclo y queso (img 5) | 80 Bs | 75 Bs |
| 6 | Súper Carnívora | Carne de res, tocino, jamón (y queso en img 5) | 85 Bs | 85 Bs |
| 7 | Criolla Chuquisaqueña | Carne de res, cebolla y pimiento retostados, rodajas de tomate y locoto (img 1). Chorizo chuquisaqueño desmenuzado, carne de res, tomate, pimentón, cebolla y locoto (img 5) | 85 Bs | 85 Bs |

### Diferencias a confirmar con el dueño
1. Atrevida de Pepperoni: 80 Bs (img 1) vs 75 Bs (img 5).
2. Deliciosa con Tocino: 80 Bs (img 1) vs 75 Bs (img 5).
3. Hawaiana y Margarita faltan en el menú oscuro (img 5).
4. Escritura: "Peperoni" (img 5) vs "Pepperoni" (img 1).
5. Criolla: img 1 no menciona chorizo; img 5 sí.
6. Súper Carnívora: img 5 agrega queso.
7. No hay precios de bebidas, extras ni tamaños además del familiar.

## Imágenes y fotos de pizza (para assets)

| Imagen | Foto de pizza | Uso como asset | Recorte necesario |
|--------|---------------|----------------|-------------------|
| 1 - Menú claro | 7 pizzas completas (una por pizza) | Foto de cada producto en la app | Recortar cada pizza en círculo, fondo blanco |
| 2 - Tamaño familiar | 1 pizza entera vista cenital | Foto principal / banner de tamaño | Recortar círculo de la pizza (sin textos ni líneas) |
| 3 - Slice | 1 porción en tabla de madera, fondo oscuro | Banner de promoción "Slice Bs 10" | Recortar la porción; útil tal cual como banner |
| 4 - QR WhatsApp | Sin pizza | No usar como asset; el QR se genera de nuevo para la app | — |
| 5 - Menú oscuro | 5 pizzas completas en plato | Fotos alternativas de producto | Recortar cada plato en círculo |

### Texto que NO debe ir en assets (rehacer en la app)
- Todos los títulos, precios, numeración y descripciones.
- Líneas, flechas, sellos ("Tamaño familiar", "Slice de pizza") y el texto de la dirección.
- Logo: hay dos versiones (img 1 redondo blanco/rojo con llama; img 3/5 circular con horno). Conviene vectorizar una sola o pedir el archivo original.

### Logo
- Img 1: arco de horno con llama + "FORNO URBANO" + "PIZZAS ARTESANALES".
- Img 3: versión circular con horno, en negro/rojo/amarillo.
- Img 4: logo circular blanco y negro "FORNO URBANO PIZZERIA" (solo para avatar de WhatsApp).

## Estado de extracción
Las imágenes no están en la carpeta del proyecto. Para recortar los assets hacen falta los archivos originales (PNG/JPG) en `assets/originales/`.
