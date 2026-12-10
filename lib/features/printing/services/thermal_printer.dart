import 'dart:io';
import 'dart:typed_data';

/// نتيجة محاولة طباعة/اتصال.
class PrintResult {
  const PrintResult._(this.ok, this.message, this.bytesSent);

  const PrintResult.success([int bytesSent = 0])
      : this._(true, null, bytesSent);

  const PrintResult.failure(String message) : this._(false, message, 0);

  final bool ok;
  final String? message;
  final int bytesSent;
}

/// توصيل الطابعة الحرارية على الشبكة (ESC/POS over TCP، بورت 9100 عادة).
/// بنفتح Socket، نبعت البايتات، ونقفل. أي فشل بيرجع برسالة واضحة للمستخدم
/// بدل ما يرمي استثناء.
class ThermalPrinter {
  const ThermalPrinter();

  static const int defaultPort = 9100;

  Future<PrintResult> printBytes(
    Uint8List bytes, {
    required String host,
    int port = defaultPort,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final address = host.trim();
    if (address.isEmpty) {
      return const PrintResult.failure(
        'مفيش عنوان للطابعة. اكتب IP الطابعة في الإعدادات.',
      );
    }
    if (port <= 0 || port > 65535) {
      return const PrintResult.failure('رقم البورت غلط.');
    }

    Socket? socket;
    try {
      socket = await Socket.connect(address, port, timeout: timeout);
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return PrintResult.success(bytes.length);
    } on SocketException catch (error) {
      return PrintResult.failure(
        'تعذر الاتصال بالطابعة ($address:$port): ${error.message}',
      );
    } catch (error) {
      return PrintResult.failure('حصل خطأ أثناء الإرسال للطابعة: $error');
    } finally {
      socket?.destroy();
    }
  }

  /// بيبعت أمر تهيئة بسيط للطابعة عشان نتأكد إن الاتصال شغال فعلًا.
  Future<PrintResult> testConnection({
    required String host,
    int port = defaultPort,
  }) =>
      printBytes(
        Uint8List.fromList(const [0x1B, 0x40]),
        host: host,
        port: port,
        timeout: const Duration(seconds: 4),
      );
}
