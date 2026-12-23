import 'package:flutter_test/flutter_test.dart';
import 'package:ropvatika_customer/core/services/chat_media_service.dart';

void main() {
  group('ChatMediaService Helper Tests', () {
    test('formatFileSize correctly formats bytes into KB, MB, GB', () {
      expect(ChatMediaService.formatFileSize(500), '500B');
      expect(ChatMediaService.formatFileSize(1024), '1.0KB');
      expect(ChatMediaService.formatFileSize(1024 * 1024), '1.0MB');
      expect(ChatMediaService.formatFileSize(2500000), '2.4MB');
      expect(ChatMediaService.formatFileSize(1024 * 1024 * 1024), '1.00GB');
      expect(ChatMediaService.formatFileSize(2 * 1024 * 1024 * 1024), '2.00GB'); // 2GB+ files
    });
  });
}
