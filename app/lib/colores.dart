// Lógica pura de ColorFoto: promedio de píxeles, formatos de color
// (HEX, RGB, HSL, HSV, CMYK) y el nombre en español más parecido.
import 'dart:math' as math;
import 'dart:typed_data';

/// Un color sRGB de 8 bits por canal.
class Rgb {
  final int r, g, b;
  const Rgb(this.r, this.g, this.b);

  factory Rgb.desdeHex(String hex) {
    final h = hex.replaceAll('#', '').trim();
    if (h.length != 6) throw FormatException('HEX inválido: $hex');
    final v = int.parse(h, radix: 16);
    return Rgb((v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF);
  }

  int get argb => 0xFF000000 | (r << 16) | (g << 8) | b;

  String get hex =>
      '#${[r, g, b].map((c) => c.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';

  String get rgb => 'rgb($r, $g, $b)';

  /// Tono 0–360, saturación y luminosidad 0–100.
  (int, int, int) get hslValores {
    final rf = r / 255, gf = g / 255, bf = b / 255;
    final maxC = math.max(rf, math.max(gf, bf)), minC = math.min(rf, math.min(gf, bf));
    final l = (maxC + minC) / 2, d = maxC - minC;
    final s = d == 0 ? 0.0 : d / (1 - (2 * l - 1).abs());
    return (_tono(rf, gf, bf, maxC, d), (s * 100).round(), (l * 100).round());
  }

  String get hsl {
    final (h, s, l) = hslValores;
    return 'hsl($h, $s%, $l%)';
  }

  String get hsv {
    final rf = r / 255, gf = g / 255, bf = b / 255;
    final maxC = math.max(rf, math.max(gf, bf)), minC = math.min(rf, math.min(gf, bf));
    final d = maxC - minC;
    final s = maxC == 0 ? 0.0 : d / maxC;
    return 'hsv(${_tono(rf, gf, bf, maxC, d)}, ${(s * 100).round()}%, ${(maxC * 100).round()}%)';
  }

  String get cmyk {
    final rf = r / 255, gf = g / 255, bf = b / 255;
    final k = 1 - math.max(rf, math.max(gf, bf));
    if (k >= 1) return 'cmyk(0%, 0%, 0%, 100%)';
    int p(double c) => ((1 - c - k) / (1 - k) * 100).round();
    return 'cmyk(${p(rf)}%, ${p(gf)}%, ${p(bf)}%, ${(k * 100).round()}%)';
  }

  /// Para código Flutter/Android: 0xFFRRGGBB
  String get flutter => '0xFF${hex.substring(1)}';

  /// Luminancia relativa (WCAG), 0 = negro, 1 = blanco.
  double get luminancia {
    double lin(int c) {
      final v = c / 255;
      return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b);
  }

  /// ¿Conviene texto oscuro encima de este color?
  bool get esClaro => luminancia > 0.4;

  /// Color en CIELAB (D65), para comparar colores como los ve el ojo.
  (double, double, double) get lab {
    double lin(int c) {
      final v = c / 255;
      return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    final rl = lin(r), gl = lin(g), bl = lin(b);
    final x = (rl * 0.4124 + gl * 0.3576 + bl * 0.1805) / 0.95047;
    final y = rl * 0.2126 + gl * 0.7152 + bl * 0.0722;
    final z = (rl * 0.0193 + gl * 0.1192 + bl * 0.9505) / 1.08883;
    double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
    final fx = f(x), fy = f(y), fz = f(z);
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  @override
  bool operator ==(Object other) => other is Rgb && other.r == r && other.g == g && other.b == b;
  @override
  int get hashCode => Object.hash(r, g, b);
  @override
  String toString() => hex;
}

int _tono(double r, double g, double b, double maxC, double d) {
  if (d == 0) return 0;
  double h;
  if (maxC == r) {
    h = ((g - b) / d) % 6;
  } else if (maxC == g) {
    h = (b - r) / d + 2;
  } else {
    h = (r - g) / d + 4;
  }
  return ((h * 60) + 360).round() % 360;
}

/// Distancia perceptual (ΔE CIE76): menos de ~2.3 el ojo casi no la nota.
double distancia(Rgb x, Rgb y) {
  final (l1, a1, b1) = x.lab;
  final (l2, a2, b2) = y.lab;
  return math.sqrt(math.pow(l1 - l2, 2) + math.pow(a1 - a2, 2) + math.pow(b1 - b2, 2));
}

/// Nombres de colores en español.
const nombresColores = <String, String>{
  'Negro': '#000000', 'Blanco': '#FFFFFF', 'Gris': '#808080', 'Gris claro': '#D3D3D3',
  'Gris oscuro': '#404040', 'Plateado': '#C0C0C0', 'Gris azulado': '#6C7A89',
  'Rojo': '#FF0000', 'Rojo oscuro': '#8B0000', 'Granate': '#800000', 'Carmesí': '#DC143C',
  'Vino': '#722F37', 'Rosado': '#FFC0CB', 'Rosa fuerte': '#FF69B4', 'Rosa palo': '#E8B4B8',
  'Fucsia': '#FF00FF', 'Morado': '#800080', 'Violeta': '#EE82EE', 'Lila': '#C8A2C8',
  'Lavanda': '#E6E6FA', 'Índigo': '#4B0082', 'Azul': '#0000FF', 'Azul marino': '#000080',
  'Azul rey': '#4169E1', 'Azul acero': '#4682B4', 'Azul cielo': '#87CEEB', 'Celeste': '#B0E0F6',
  'Azul petróleo': '#1F4E5F', 'Turquesa': '#40E0D0', 'Cian': '#00FFFF', 'Verde azulado': '#008080',
  'Verde agua': '#7FFFD4', 'Verde': '#008000', 'Verde bosque': '#228B22', 'Verde lima': '#32CD32',
  'Verde fosforescente': '#39FF14', 'Verde menta': '#98FF98', 'Verde oliva': '#808000',
  'Verde musgo': '#8A9A5B', 'Verde oscuro': '#013220', 'Amarillo': '#FFFF00',
  'Amarillo limón': '#FFF44F', 'Mostaza': '#E1AD01', 'Dorado': '#FFD700', 'Crema': '#FFFDD0',
  'Beige': '#F5F5DC', 'Arena': '#C2B280', 'Naranja': '#FFA500', 'Naranja oscuro': '#FF8C00',
  'Coral': '#FF7F50', 'Salmón': '#FA8072', 'Durazno': '#FFDAB9', 'Terracota': '#E2725B',
  'Ocre': '#CC7722', 'Marrón': '#8B4513', 'Café': '#6F4E37', 'Chocolate': '#D2691E',
  'Caramelo': '#AF6E4D', 'Piel': '#F1C27D',
};

final _paleta = {for (final e in nombresColores.entries) e.key: Rgb.desdeHex(e.value)};

/// El nombre más parecido y qué tan parecido es.
(String, double) nombreMasParecido(Rgb c) {
  var mejor = '', menor = double.infinity;
  _paleta.forEach((nombre, ref) {
    final d = distancia(c, ref);
    if (d < menor) {
      menor = d;
      mejor = nombre;
    }
  });
  return (mejor, menor);
}

/// "Verde azulado" si es casi igual; "parecido a Verde azulado" si no tanto.
String describir(Rgb c) {
  final (nombre, d) = nombreMasParecido(c);
  return d < 6 ? nombre : 'Parecido a $nombre';
}

/// Promedio de los píxeles dentro de un círculo de [radio] alrededor de (x, y).
/// [rgba] son los bytes de la imagen: 4 por píxel, fila por fila.
/// Promediar evita que un solo píxel con ruido de la cámara engañe.
Rgb promedio(Uint8List rgba, int ancho, int alto, int x, int y, int radio) {
  var sr = 0, sg = 0, sb = 0, n = 0;
  for (var dy = -radio; dy <= radio; dy++) {
    final py = y + dy;
    if (py < 0 || py >= alto) continue;
    for (var dx = -radio; dx <= radio; dx++) {
      final px = x + dx;
      if (px < 0 || px >= ancho || dx * dx + dy * dy > radio * radio) continue;
      final i = (py * ancho + px) * 4;
      sr += rgba[i];
      sg += rgba[i + 1];
      sb += rgba[i + 2];
      n++;
    }
  }
  if (n == 0) return const Rgb(0, 0, 0);
  return Rgb((sr / n).round(), (sg / n).round(), (sb / n).round());
}

/// Todos los formatos, en el orden en que se muestran.
List<(String, String)> formatos(Rgb c) => [
      ('HEX', c.hex),
      ('RGB', c.rgb),
      ('HSL', c.hsl),
      ('HSV', c.hsv),
      ('CMYK', c.cmyk),
      ('Flutter', c.flutter),
    ];
