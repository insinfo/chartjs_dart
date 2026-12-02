// Hand-written tests for the chartjs-color port (expected values computed
// with the original JS in referencias/deps under node). The exhaustive
// comparison against the JS lives in color_oracle_test.dart.
import 'package:chartjs_dart/src/color/color.dart';
import 'package:chartjs_dart/src/color/color_convert.dart';
import 'package:chartjs_dart/src/color/color_name.dart';
import 'package:chartjs_dart/src/color/color_string.dart' as colorString;
import 'package:chartjs_dart/src/color/conversions.dart' as conversions;
import 'package:test/test.dart';

void main() {
  group('parsing', () {
    test('hex short/long, rgb/rgba, percent, hsl/hsla, hwb, keywords', () {
      expect(Color('#f00').rgbaArray(), [255, 0, 0, 1]);
      expect(Color('#36A2EB').rgbArray(), [54, 162, 235]);
      expect(Color('rgba(255, 99, 132, 0.2)').rgbaArray(), [255, 99, 132, 0.2]);
      expect(Color('rgb(300, -20, 10)').rgbArray(), [255, 0, 10]);
      expect(Color('rgb(10%, 20%, 30%)').rgbArray(), [26, 51, 77]);
      expect(Color('hsla(240, 100%, 50%, 0.3)').rgbaArray(), [0, 0, 255, 0.3]);
      expect(Color('hwb(60, 20%, 30%)').values['rgb'], [179, 179, 51]);
      expect(Color('rebeccapurple').rgbArray(), [102, 51, 153]);
      expect(Color('  blue  ').rgbArray(), [0, 0, 255]);
      expect(Color('transparent').rgbaArray(), [0, 0, 0, 0]);
    });

    test('maps (short and long channel names)', () {
      expect(
          Color(<String, dynamic>{'r': 10, 'g': 20, 'b': 30, 'a': 0.4}).hsl(),
          <String, dynamic>{'h': 210, 's': 50, 'l': 8, 'a': 0.4});
      expect(Color(<String, dynamic>{'c': 10, 'm': 20, 'y': 30, 'k': 40}).rgb(),
          <String, dynamic>{'r': 138, 'g': 122, 'b': 107});
      expect(
          Color(<String, dynamic>{
            'red': 1,
            'green': 2,
            'blue': 3,
            'alpha': 0.2
          }).rgbaString(),
          'rgba(1, 2, 3, 0.2)');
    });

    test('invalid inputs leave valid == false', () {
      for (final Object? input in <Object?>[
        'notacolor',
        '',
        '#ab',
        'foo bar',
        null,
        42,
        <int>[255, 0, 0],
        <String, dynamic>{'g': 10}
      ]) {
        final c = Color(input);
        expect(c.valid, isFalse, reason: '$input');
        expect(c.isValid(), isFalse);
        expect(c.rgbString(), 'rgb(0, 0, 0)');
      }
    });

    test('factory returns the same instance for a Color', () {
      final c = Color('red');
      expect(identical(Color(c), c), isTrue);
    });

    test('colorString functions', () {
      expect(colorString.getRgba('#abc'), [170, 187, 204, 1]);
      expect(colorString.getRgba('nope'), isNull);
      expect(colorString.getHsla('hsl(400deg, 50%, 50%)'), [360, 50, 50, 1]);
      expect(colorString.getHwb('hwb(0, 60%, 60%, 0.5)'), [0, 60, 60, 0.5]);
      expect(colorString.getRgb('rgba(1,2,3,0.5)'), [1, 2, 3]);
      expect(colorString.getHsl('hsla(1, 2%, 3%, 0.5)'), [1, 2, 3]);
      expect(colorString.getAlpha('hwb(1, 2%, 3%, 0.25)'), 0.25);
      expect(colorString.hexString(<num>[255, 0, 10]), '#FF000A');
      expect(colorString.hexString(<num>[10.5, 0.1, 255.75]),
          '#A.80.1999999999999AFF.C');
      expect(colorString.rgbString(<num>[1, 2, 3, 0.5]), 'rgba(1, 2, 3, 0.5)');
      expect(colorString.percentaString(<num>[255, 128, 0], 0),
          'rgba(100%, 50%, 0%, 1)');
      expect(colorString.hwbString(<num>[1, 2, 3], 0.5), 'hwb(1, 2%, 3%, 0.5)');
      expect(colorString.keyword(<num>[0, 255, 255]), 'cyan');
      expect(colorString.keyword(<num>[1, 2, 3]), isNull);
      // The parse result is a copy: colorNames stays untouched.
      colorString.getRgba('red')![0] = 1;
      expect(colorNames['red'], [255, 0, 0]);
    });
  });

  group('conversions', () {
    test('rgb -> hsl/hsv/hwb/cmyk stored in values', () {
      final c = Color('#36a2eb');
      expect(c.values['hsl'], [204, 82, 57]);
      expect(c.values['hsv'], [204, 77, 92]);
      expect(c.values['hwb'], [204, 21, 8]);
      expect(c.values['cmyk'], [77, 31, 0, 8]);
      expect(c.values['alpha'], 1);
    });

    test('convert (rounded), raw and Converter', () {
      expect(convert.rgb['hsl']!(54, 162, 235), [204, 82, 57]);
      expect(convert['rgb']['cmyk'](<int>[54, 162, 235]), [77, 31, 0, 8]);
      expect(convert.fn('rgb2hslRaw')!(<num>[54, 162, 235]),
          [204.19889502762433, 81.90045248868776, 56.666666666666664]);
      expect(convert.rgb['keyword']!(<num>[255, 0, 0]), 'red');
      expect(convert.keyword['rgb']!('navy'), [0, 0, 128]);
      expect(convert.hsl['rgb']!(<num>[204, 82, 57]), [55, 163, 235]);
      expect(convert.rgb['lab']!(<num>[54, 162, 235]), [64, -6, -45]);
      expect(convert.rgb['lch']!(<num>[54, 162, 235]), [64, 46, 263]);

      final k = convert();
      expect(k.rgb(54, 162, 235), same(k));
      expect(k.hsl(), [204, 82, 57]);
      expect(k.hsv(), [204, 77, 92]);
      expect(convert().keyword('teal').rgb(), [0, 128, 128]);
    });

    test('conversions library (raw functions)', () {
      expect(conversions.rgb2keyword(<num>[255, 255, 255]), 'white');
      expect(conversions.rgb2keyword(<num>[0, 255, 255]),
          'cyan'); // later key wins
      expect(conversions.keyword2rgb('unknown'), isNull);
      expect(conversions.hsv2rgb(<num>[-60, 50, 50]), isNull); // JS undefined
    });
  });

  group('manipulation', () {
    test('lighten/darken/negate/rotate/greyscale/desaturate/whiten/blacken',
        () {
      expect(Color('#36a2eb').lighten(0.2).hexString(), '#6ABBF0');
      expect(Color('#36a2eb').darken(0.5).rgbString(), 'rgb(13, 86, 135)');
      expect(Color('#36a2eb').negate().hexString(), '#C95D14');
      expect(Color('#36a2eb').rotate(180).hslString(), 'hsl(24, 82%, 57%)');
      expect(Color('#36a2eb').greyscale().rgbString(), 'rgb(138, 138, 138)');
      expect(Color('#36a2eb').desaturate(1).hexString(), '#919191');
      expect(Color('#36a2eb').whiten(0.5).hwbString(), 'hwb(204, 32%, 8%)');
      expect(Color('#36a2eb').blacken(0.5).hwbString(), 'hwb(204, 21%, 12%)');
    });

    test('channels: getters and setters', () {
      final c = Color('#36a2eb');
      expect(c.red(), 54);
      expect(c.hue(), 204);
      expect(c.red(54), same(c));
      expect(c.green(300).green(), 255);
      expect(Color('#36a2eb').hue(400).hslString(), 'hsl(40, 82%, 57%)');
      expect(Color('#36a2eb').hue(-30).hslString(), 'hsl(330, 82%, 57%)');
    });

    test('alpha, clearer, opaquer', () {
      final c = Color('rgba(255,0,0,0.6)');
      expect(c.alpha(0.5 * c.alpha()).rgbaString(), 'rgba(255, 0, 0, 0.3)');
      expect(Color('rgba(255,0,0,0.6)').clearer(0.5).alpha(), 0.3);
      expect(
          Color('rgba(255,0,0,0.6)').opaquer(0.5).alpha(), 0.8999999999999999);
      expect(Color('red').alpha(2).alpha(), 1);
      expect(Color('red').alpha(1).rgbString(), 'rgb(255, 0, 0)');
    });

    test('mix', () {
      expect(
          Color('white').mix(Color('black')).rgbString(), 'rgb(128, 128, 128)');
      expect(Color('rgba(0,0,255,0.2)').mix(Color('red'), 0.3).rgbaString(),
          'rgba(243, 0, 12, 0.76)');
    });

    test('luminosity/contrast/level/rgbNumber/percentString/dark/light', () {
      final c = Color('#36a2eb');
      expect(c.luminosity(), closeTo(0.3262308911595699, 1e-15));
      expect(c.contrast(Color('white')), closeTo(2.790839414498439, 1e-14));
      expect(c.level(Color('black')), 'AAA');
      expect(c.rgbNumber(), 3580651);
      expect(c.percentString(), 'rgb(21%, 64%, 92%)');
      expect(Color('black').dark(), isTrue);
      expect(Color('white').light(), isTrue);
    });

    test('clone copies values (and, like the JS, not valid)', () {
      final c = Color('rgba(1, 2, 3, 0.5)');
      final d = c.clone();
      expect(d.values, c.values);
      expect(identical(d.values['rgb'], c.values['rgb']), isFalse);
      expect(d.valid, isFalse);
      d.red(100);
      expect(c.red(), 1);
    });

    test('Chart.js usage patterns', () {
      expect(
          Color('rgba(255, 99, 132, 0.2)')
              .saturate(0.5)
              .darken(0.1)
              .rgbString(),
          'rgba(255, 61, 103, 0.2)');
      expect(Color('red').mix(Color('blue'), 0.123456).rgbString(),
          'rgb(31, 0, 224)');
      expect(
          Color('#ff6384').alpha(0.35).rgbString(), 'rgba(255, 99, 132, 0.35)');
      expect(
          Color('red').toJSON(), <String, dynamic>{'r': 255, 'g': 0, 'b': 0});
    });
  });
}
