import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'colores.dart';

/// Con --dart-define=DEMO=true abre directo la imagen de ejemplo (para capturas).
const demo = bool.fromEnvironment('DEMO');

void main() => runApp(const ColorFotoApp());

class ColorFotoApp extends StatelessWidget {
  const ColorFotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ColorFoto',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C3AED)),
        useMaterial3: true,
      ),
      home: const Inicio(),
    );
  }
}

/// Colores guardados en el teléfono, el más nuevo primero.
class Guardados {
  static const _clave = 'colores';
  static Future<List<String>> leer() async =>
      (await SharedPreferences.getInstance()).getStringList(_clave) ?? [];
  static Future<List<String>> agregar(String hex) async {
    final p = await SharedPreferences.getInstance();
    final lista = [hex, ...(p.getStringList(_clave) ?? []).where((h) => h != hex)].take(60).toList();
    await p.setStringList(_clave, lista);
    return lista;
  }

  static Future<List<String>> quitar(String hex) async {
    final p = await SharedPreferences.getInstance();
    final lista = (p.getStringList(_clave) ?? []).where((h) => h != hex).toList();
    await p.setStringList(_clave, lista);
    return lista;
  }
}

void copiar(BuildContext context, String etiqueta, String valor) {
  Clipboard.setData(ClipboardData(text: valor));
  HapticFeedback.lightImpact();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$etiqueta copiado: $valor'), duration: const Duration(seconds: 2)));
}

// ---------------------------------------------------------------- Inicio

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  List<String> guardados = [];
  bool cargando = false;

  @override
  void initState() {
    super.initState();
    Guardados.leer().then((g) => setState(() => guardados = g));
    if (demo) WidgetsBinding.instance.addPostFrameCallback((_) => _abrirEjemplo());
  }

  Future<void> _elegir(ImageSource origen) async {
    try {
      final foto = await ImagePicker().pickImage(source: origen, maxWidth: 2000, maxHeight: 2000);
      if (foto == null) return;
      setState(() => cargando = true);
      final codec = await ui.instantiateImageCodec(await foto.readAsBytes());
      final imagen = (await codec.getNextFrame()).image;
      await _abrir(imagen);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(origen == ImageSource.camera
              ? 'No se pudo abrir la cámara.'
              : 'No se pudo abrir la foto.')));
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> _abrirEjemplo() async {
    setState(() => cargando = true);
    final imagen = await imagenDeEjemplo();
    await _abrir(imagen);
    if (mounted) setState(() => cargando = false);
  }

  Future<void> _abrir(ui.Image imagen) async {
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (datos == null || !mounted) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => Selector(imagen: imagen, pixeles: datos.buffer.asUint8List())));
    final g = await Guardados.leer();
    if (mounted) setState(() => guardados = g);
  }

  void _verGuardado(String hex) {
    final c = Rgb.desdeHex(hex);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Muestra(color: c, alto: 90),
          for (final (etiqueta, valor) in formatos(c)) FilaFormato(etiqueta: etiqueta, valor: valor),
          TextButton.icon(
            onPressed: () async {
              final g = await Guardados.quitar(hex);
              setState(() => guardados = g);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Quitar de mis colores'),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              Row(children: [
                const Arcoiris(tamano: 44),
                const SizedBox(width: 12),
                Text('ColorFoto',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 8),
              const Text('Saca una foto, toca un punto y te digo su color en HEX, RGB, HSL, HSV y CMYK.'),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: cargando ? null : () => _elegir(ImageSource.camera),
                icon: const Icon(Icons.photo_camera),
                label: const Padding(padding: EdgeInsets.all(14), child: Text('Tomar foto', style: TextStyle(fontSize: 17))),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: cargando ? null : () => _elegir(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Padding(padding: EdgeInsets.all(14), child: Text('Elegir de la galería', style: TextStyle(fontSize: 17))),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: cargando ? null : _abrirEjemplo,
                icon: const Icon(Icons.palette_outlined),
                label: const Text('Probar con una imagen de ejemplo'),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Text('Mis colores', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                if (guardados.isNotEmpty) Text('${guardados.length}', style: TextStyle(color: esquema.outline)),
              ]),
              const SizedBox(height: 10),
              if (guardados.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: esquema.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('Toca el ♡ al elegir un color para guardarlo aquí.', textAlign: TextAlign.center),
                )
              else
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    for (final hex in guardados)
                      InkWell(
                        onTap: () => _verGuardado(hex),
                        borderRadius: BorderRadius.circular(14),
                        child: Ink(
                          decoration: BoxDecoration(
                            color: Color(Rgb.desdeHex(hex).argb),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: esquema.outlineVariant),
                          ),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(hex,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Rgb.desdeHex(hex).esClaro ? Colors.black87 : Colors.white)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              Text(
                'Consejo: la luz cambia el color de una foto. Para acercarte al color real, usa luz natural y evita sombras.',
                style: TextStyle(color: esquema.outline, fontSize: 13),
              ),
            ],
          ),
          if (cargando) const Center(child: CircularProgressIndicator()),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Selector

class Selector extends StatefulWidget {
  final ui.Image imagen;
  final Uint8List pixeles;
  const Selector({super.key, required this.imagen, required this.pixeles});

  @override
  State<Selector> createState() => _SelectorState();
}

class _SelectorState extends State<Selector> {
  late Offset punto = Offset(widget.imagen.width / 2, widget.imagen.height / 2);
  int radio = 3;
  bool tocando = false;
  bool guardado = false;
  late Rgb color = _medir();

  Rgb _medir() => promedio(widget.pixeles, widget.imagen.width, widget.imagen.height,
      punto.dx.floor(), punto.dy.floor(), radio);

  /// Dónde queda la imagen dentro del espacio disponible (ajustada sin recortar).
  (Offset, double) _encaje(Size espacio) {
    final escala = math.min(espacio.width / widget.imagen.width, espacio.height / widget.imagen.height);
    final ancho = widget.imagen.width * escala, alto = widget.imagen.height * escala;
    return (Offset((espacio.width - ancho) / 2, (espacio.height - alto) / 2), escala);
  }

  void _mover(Offset local, Size espacio) {
    final (origen, escala) = _encaje(espacio);
    final p = (local - origen) / escala;
    setState(() {
      punto = Offset(p.dx.clamp(0, widget.imagen.width - 1.0), p.dy.clamp(0, widget.imagen.height - 1.0));
      color = _medir();
      guardado = false;
    });
  }

  @override
  void initState() {
    super.initState();
    if (demo) {
      // Apunta a la muestra "Verde azulado" de la imagen de ejemplo.
      punto = Offset(widget.imagen.width * 0.1375, widget.imagen.height * 0.776);
      color = _medir();
    }
  }

  @override
  Widget build(BuildContext context) {
    final (nombre, _) = nombreMasParecido(color);
    return Scaffold(
      backgroundColor: const Color(0xFF111111),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
        title: const Text('Toca o arrastra sobre la foto'),
        titleTextStyle: const TextStyle(fontSize: 16, color: Colors.white),
      ),
      body: Column(children: [
        Expanded(
          child: LayoutBuilder(builder: (context, caja) {
            final espacio = caja.biggest;
            final (origen, escala) = _encaje(espacio);
            return GestureDetector(
              onPanDown: (d) {
                tocando = true;
                _mover(d.localPosition, espacio);
              },
              onPanUpdate: (d) => _mover(d.localPosition, espacio),
              onPanEnd: (_) => setState(() => tocando = false),
              onPanCancel: () => setState(() => tocando = false),
              child: CustomPaint(
                size: espacio,
                painter: Lupa(
                  imagen: widget.imagen,
                  punto: punto,
                  origen: origen,
                  escala: escala,
                  radio: radio,
                  color: Color(color.argb),
                  grande: tocando || demo,
                ),
              ),
            );
          }),
        ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Color(color.argb),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(describir(color), style: const TextStyle(fontSize: 15)),
                      GestureDetector(
                        onTap: () => copiar(context, 'HEX', color.hex),
                        child: Text(color.hex,
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      ),
                    ]),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Guardar en mis colores',
                    onPressed: () async {
                      await Guardados.agregar(color.hex);
                      setState(() => guardado = true);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$nombre guardado'), duration: const Duration(seconds: 2)));
                      }
                    },
                    icon: Icon(guardado ? Icons.favorite : Icons.favorite_border),
                  ),
                ]),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('1 píxel')),
                      ButtonSegment(value: 3, label: Text('Promedio')),
                      ButtonSegment(value: 10, label: Text('Zona grande')),
                    ],
                    selected: {radio},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() {
                      radio = s.first;
                      color = _medir();
                    }),
                  ),
                ),
                const SizedBox(height: 4),
                for (final (etiqueta, valor) in formatos(color).skip(1))
                  FilaFormato(etiqueta: etiqueta, valor: valor, compacta: true),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Dibuja la foto, el anillo donde apuntas y una lupa con los píxeles ampliados.
class Lupa extends CustomPainter {
  final ui.Image imagen;
  final Offset punto, origen;
  final double escala;
  final int radio;
  final Color color;
  final bool grande;

  Lupa({
    required this.imagen,
    required this.punto,
    required this.origen,
    required this.escala,
    required this.radio,
    required this.color,
    required this.grande,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fuente = Rect.fromLTWH(0, 0, imagen.width.toDouble(), imagen.height.toDouble());
    final destino = Rect.fromLTWH(origen.dx, origen.dy, imagen.width * escala, imagen.height * escala);
    canvas.drawImageRect(imagen, fuente, destino, Paint()..filterQuality = FilterQuality.medium);

    final enPantalla = origen + punto * escala;
    final anillo = math.max(radio * escala, 7.0);
    canvas.drawCircle(enPantalla, anillo + 2, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.black54);
    canvas.drawCircle(enPantalla, anillo + 2, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white);

    // Lupa: arriba del dedo (o abajo si no cabe).
    const r = 58.0;
    final arriba = enPantalla.dy - 120 > r;
    final centro = Offset(
      enPantalla.dx.clamp(r + 6, size.width - r - 6),
      arriba ? enPantalla.dy - 110 : enPantalla.dy + 110,
    );
    final zoom = grande ? 15.0 : 21.0; // píxeles de la foto que entran en la lupa
    final region = Rect.fromCenter(center: punto, width: zoom, height: zoom);
    final circulo = Rect.fromCircle(center: centro, radius: r);

    canvas.drawCircle(centro, r + 7, Paint()..color = Colors.black38);
    canvas.save();
    canvas.clipPath(Path()..addOval(circulo));
    canvas.drawRect(circulo, Paint()..color = Colors.black);
    canvas.drawImageRect(imagen, region, circulo, Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
    canvas.drawCircle(centro, r + 3, Paint()..style = PaintingStyle.stroke..strokeWidth = 7..color = color);
    canvas.drawCircle(centro, r + 7, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white);

    // Mira en el centro de la lupa, del tamaño del área promediada.
    final lado = math.max((radio * 2 + 1) * (2 * r / zoom), 6.0);
    final mira = Rect.fromCenter(center: centro, width: lado, height: lado);
    canvas.drawRect(mira, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.black54);
    canvas.drawRect(mira, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white);
  }

  @override
  bool shouldRepaint(Lupa old) =>
      old.punto != punto || old.radio != radio || old.escala != escala || old.grande != grande || old.imagen != imagen;
}

// ---------------------------------------------------------------- Piezas

class FilaFormato extends StatelessWidget {
  final String etiqueta, valor;
  final bool compacta;
  const FilaFormato({super.key, required this.etiqueta, required this.valor, this.compacta = false});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: compacta,
      visualDensity: compacta ? const VisualDensity(vertical: -3) : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: SizedBox(
        width: 58,
        child: Text(etiqueta,
            style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
      ),
      title: Text(valor, style: const TextStyle(fontFamily: 'Menlo', fontSize: 15)),
      trailing: const Icon(Icons.copy_rounded, size: 18),
      onTap: () => copiar(context, etiqueta, valor),
    );
  }
}

class Muestra extends StatelessWidget {
  final Rgb color;
  final double alto;
  const Muestra({super.key, required this.color, this.alto = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: alto,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: Color(color.argb), borderRadius: BorderRadius.circular(18)),
      alignment: Alignment.center,
      child: Text('${describir(color)} · ${color.hex}',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, color: color.esClaro ? Colors.black87 : Colors.white)),
    );
  }
}

class Arcoiris extends StatelessWidget {
  final double tamano;
  const Arcoiris({super.key, required this.tamano});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: [
          Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00), Color(0xFF00FFFF),
          Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
        ]),
      ),
      child: Center(
        child: Container(
          width: tamano * 0.38,
          height: tamano * 0.38,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// Imagen de ejemplo dibujada por la app: un arcoíris y muestras con nombre.
Future<ui.Image> imagenDeEjemplo() async {
  const ancho = 1200.0, alto = 1600.0;
  final grabadora = ui.PictureRecorder();
  final c = Canvas(grabadora);
  const arriba = Rect.fromLTWH(0, 0, ancho, 900);
  c.drawRect(
    arriba,
    Paint()
      ..shader = const LinearGradient(colors: [
        Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00), Color(0xFF00FFFF),
        Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
      ]).createShader(arriba),
  );
  c.drawRect(
    arriba,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF), Color(0x00000000), Color(0xFF000000)],
        stops: [0, 0.35, 0.65, 1],
      ).createShader(arriba),
  );
  c.drawRect(const Rect.fromLTWH(0, 900, ancho, 700), Paint()..color = const Color(0xFFF4F4F5));
  const muestras = [
    'Rojo', 'Naranja', 'Amarillo', 'Verde bosque', 'Verde azulado', 'Azul rey',
    'Morado', 'Rosa fuerte', 'Café', 'Terracota', 'Celeste', 'Gris oscuro',
  ];
  for (var i = 0; i < muestras.length; i++) {
    final col = i % 4, fila = i ~/ 4;
    final rect = Rect.fromLTWH(40 + col * 290.0, 940 + fila * 215.0, 250, 175);
    final rgb = Rgb.desdeHex(nombresColores[muestras[i]]!);
    c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(24)), Paint()..color = Color(rgb.argb));
  }
  final foto = grabadora.endRecording();
  return foto.toImage(ancho.toInt(), alto.toInt());
}
