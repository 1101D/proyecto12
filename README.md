# ColorFoto 🎨📷

App para **iPhone** (Flutter / iOS) que saca una foto, te deja tocar cualquier punto
y te dice su color en **HEX, RGB, HSL, HSV, CMYK** y formato Flutter, con el nombre
en español más parecido.

<p>
<img src="captura-inicio.png" width="260" alt="Pantalla de inicio">
<img src="captura-selector.png" width="260" alt="Selector de color con lupa">
</p>

## Qué hace

- **Foto o galería:** saca una foto con la cámara o elige una de tus fotos.
- **Lupa:** al tocar o arrastrar aparece una lupa con los píxeles ampliados,
  para apuntar justo donde quieres.
- **Promedio:** puedes medir 1 píxel, un promedio chico o una zona grande.
  Promediar evita que el ruido de la cámara cambie el resultado.
- **Formatos:** HEX, RGB, HSL, HSV, CMYK y `0xFFRRGGBB` (Flutter); con un toque se copian.
- **Nombre del color:** busca el más parecido entre ~60 nombres en español,
  comparando en el espacio CIELAB (como lo percibe el ojo, no como lo guarda el computador).
- **Mis colores:** guarda tus favoritos en el teléfono.
- **Imagen de ejemplo** para probarla sin cámara.

> Una foto nunca da el color 100 % real: la luz y el ajuste automático de la cámara
> lo cambian. Para acercarte, usa luz natural y evita sombras.

## Cómo está hecha

| Archivo | Qué contiene |
|---|---|
| `app/lib/colores.dart` | Conversión a HEX/RGB/HSL/HSV/CMYK, CIELAB, nombres y promedio de píxeles |
| `app/lib/main.dart` | Inicio, selector con lupa (`CustomPainter`) y colores guardados |
| `app/test/` | Tests de la lógica de colores |

Paquetes: `image_picker`, `shared_preferences`. Los píxeles se leen con
`ui.Image.toByteData` (sin librerías de imágenes).

## Probarla

Necesitas un Mac con Xcode.

```bash
cd app
flutter test
flutter run            # en el simulador o en tu iPhone conectado por cable
```

Para instalarla en un iPhone propio, abre `app/ios/Runner.xcworkspace` en Xcode,
elige tu Apple ID en *Signing & Capabilities* y presiona ▶.
