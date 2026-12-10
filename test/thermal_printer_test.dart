import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:baseet/features/printing/services/thermal_printer.dart';

/// اتصال حقيقي: بنفتح سيرفر TCP محلي (زي الطابعة)، بنبعت بايتات ESC/POS،
/// وبنقارن اللي وصل باللي اتبعت. وكمان بنجرب الفشل على بورت مقفول.
void main() {
  test('بيبعت بايتات ESC/POS على TCP فعلًا', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final received = <int>[];
    final done = Completer<void>();

    server.listen((socket) {
      socket.listen(
        (data) => received.addAll(data),
        onDone: () {
          if (!done.isCompleted) done.complete();
          socket.destroy();
        },
      );
    });

    final payload = Uint8List.fromList([
      0x1B,
      0x40,
      0x1D,
      0x76,
      0x30,
      0x00,
      1,
      2,
      3,
    ]);
    final result = await const ThermalPrinter().printBytes(
      payload,
      host: '127.0.0.1',
      port: server.port,
    );

    await done.future.timeout(const Duration(seconds: 5));
    await server.close();

    expect(result.ok, isTrue, reason: result.message);
    expect(result.bytesSent, payload.length);
    expect(received, payload);
  });

  test('بورت مقفول بيرجع رسالة فشل واضحة', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close();

    final result = await const ThermalPrinter().printBytes(
      Uint8List.fromList([1, 2, 3]),
      host: '127.0.0.1',
      port: port,
    );

    expect(result.ok, isFalse);
    expect(result.message, isNotNull);
  });

  test('عنوان فاضي بيرجع رسالة إعداد', () async {
    final result = await const ThermalPrinter().printBytes(
      Uint8List(0),
      host: '  ',
    );
    expect(result.ok, isFalse);
    expect(result.message, contains('IP'));
  });
}
