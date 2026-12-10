import 'dart:typed_data';

import 'package:color_foto/colores.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HEX ida y vuelta', () {
    expect(const Rgb(15, 157, 138).hex, '#0F9D8A');
    expect(Rgb.desdeHex('#0f9d8a'), const Rgb(15, 157, 138));
    expect(Rgb.desdeHex('FF8000'), const Rgb(255, 128, 0));
  });

  test('formatos de colores conocidos', () {
    const rojo = Rgb(255, 0, 0);
    expect(rojo.rgb, 'rgb(255, 0, 0)');
    expect(rojo.hsl, 'hsl(0, 100%, 50%)');
    expect(rojo.hsv, 'hsv(0, 100%, 100%)');
    expect(rojo.cmyk, 'cmyk(0%, 100%, 100%, 0%)');
    expect(rojo.flutter, '0xFFFF0000');
    expect(const Rgb(0, 128, 128).hsl, 'hsl(180, 100%, 25%)');
    expect(const Rgb(0, 0, 0).cmyk, 'cmyk(0%, 0%, 0%, 100%)');
    expect(const Rgb(255, 255, 255).hsl, 'hsl(0, 0%, 100%)');
    expect(const Rgb(70, 130, 180).hsv, 'hsv(207, 61%, 71%)');
  });

  test('nombre más parecido', () {
    expect(describir(const Rgb(255, 0, 0)), 'Rojo');
    expect(describir(const Rgb(0, 128, 128)), 'Verde azulado');
    expect(nombreMasParecido(const Rgb(250, 2, 4)).$1, 'Rojo');
    expect(nombreMasParecido(const Rgb(10, 10, 12)).$1, 'Negro');
    expect(describir(const Rgb(90, 40, 200)), startsWith('Parecido a'));
  });

  test('promedio de píxeles en un círculo', () {
    // Imagen de 3x1: rojo, verde, azul.
    final px = Uint8List.fromList([255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255]);
    expect(promedio(px, 3, 1, 1, 0, 0), const Rgb(0, 255, 0));
    expect(promedio(px, 3, 1, 1, 0, 1), const Rgb(85, 85, 85));
    expect(promedio(px, 3, 1, 0, 0, 1), const Rgb(128, 128, 0)); // borde: solo 2 píxeles
  });

  test('texto claro u oscuro según el fondo', () {
    expect(const Rgb(255, 255, 0).esClaro, isTrue);
    expect(const Rgb(0, 0, 128).esClaro, isFalse);
  });

  test('todos los nombres de la paleta son HEX válidos y únicos', () {
    final valores = nombresColores.values.map(Rgb.desdeHex).toList();
    expect(valores.toSet().length, valores.length);
  });
}
