// lib/core/network/whatsapp_launcher.dart
//
// url_launcher ile WhatsApp yönlendirmesi.
// Mimari dokümanda tanımlanan launchWhatsApp() metodunun implementasyonu.

import 'package:url_launcher/url_launcher.dart';

class WhatsAppLauncher {
  /// Verilen telefon numarasına [text] içerikli mesaj taslağıyla WhatsApp açar.
  ///
  /// [phone]: Uluslararası formatta, + veya boşluk olmadan. Örn: "905321234567"
  /// [text]: Önceden doldurulacak mesaj metni.
  static Future<bool> launch({
    required String phone,
    String text = '',
  }) async {
    // Numarayı temizle: +, -, boşluk kaldır
    final cleaned = phone.replaceAll(RegExp(r'[\s\-+\(\)]'), '');

    final uri = Uri.parse(
      'https://wa.me/$cleaned?text=${Uri.encodeComponent(text)}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  /// İlan için hazır mesaj taslağı oluşturur.
  static String buildListingMessage(String listingTitle) {
    return 'Merhaba! "$listingTitle" ilanına ilgi duyuyorum. Müsait misiniz?';
  }
}
