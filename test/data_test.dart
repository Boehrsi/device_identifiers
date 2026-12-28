import 'dart:typed_data';

import 'package:device_identifiers/sources/android.dart';
import 'package:http/http.dart';
import 'package:test/test.dart';

import '../output/device_identifiers.dart';

void main() {
  test('No iOS match', () {
    final model = 'ios';
    final result = lookupIosName(model);
    expect(result, model);
  });

  test('iOS match', () {
    final model = 'iPhone7,2';
    final result = lookupIosName(model);
    expect(result, 'iPhone 6');
  });

  test('No Android match', () {
    final model = 'android';
    final result = lookupAndroidName(model);
    expect(result, model);
  });

  test('Android match', () {
    final model = 'KB2005';
    final result = lookupAndroidName(model);
    expect(result, 'OnePlus 8T');
  });

  group('Android CSV decode', () {
    Response utf16Response(String content) {
      final codeUnits = Uint16List.fromList(content.codeUnits);
      return Response.bytes(codeUnits.buffer.asUint8List(), 200);
    }

    test('decodes standard rows, quoted commas, and skips blank lines', () {
      const rawCsv =
          'Retail Branding,Marketing Name,Device,Model\n'
          '\n'
          'OnePlus,OnePlus 8T,OnePlus8T,KB2005\n'
          'Acme,"Widget, Pro",widget_pro,WP-1\r\n'
          '\r\n';

      final rows = decode(utf16Response(rawCsv));

      expect(rows, [
        ['Retail Branding', 'Marketing Name', 'Device', 'Model'],
        ['OnePlus', 'OnePlus 8T', 'OnePlus8T', 'KB2005'],
        ['Acme', 'Widget, Pro', 'widget_pro', 'WP-1'],
      ]);
    });

    test('keeps numeric and literal fields as strings without dynamic typing',
        () {
      const rawCsv = 'Acme,007,0x1F,12345678901234567890\n'
          'Acme,true,NaN,Infinity\n';

      final rows = decode(utf16Response(rawCsv));

      expect(rows, [
        ['Acme', '007', '0x1F', '12345678901234567890'],
        ['Acme', 'true', 'NaN', 'Infinity'],
      ]);
    });

    test('keeps delimiter-only rows which removeNullOrEmpty filters out', () {
      const rawCsv = 'Retail Branding,Marketing Name,Device,Model\n'
          ',,,\n'
          'OnePlus,OnePlus 8T,OnePlus8T,KB2005\n';

      final rows = decode(utf16Response(rawCsv));
      expect(rows, hasLength(3));
      expect(rows[1], ['', '', '', '']);

      removeNullOrEmpty(rows);
      expect(rows, [
        ['Retail Branding', 'Marketing Name', 'Device', 'Model'],
        ['OnePlus', 'OnePlus 8T', 'OnePlus8T', 'KB2005'],
      ]);
    });
  });
}
