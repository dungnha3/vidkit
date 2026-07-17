import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/subtitle_service.dart';

void main() {
  group('SubtitleService', () {
    test('parses SRT format correctly', () {
      const srt = '''
1
00:00:01,000 --> 00:00:04,000
Hello, world!

2
00:00:05,500 --> 00:00:08,500
This is a subtitle test.
Second line.
''';
      final entries = SubtitleService.parse(srt);
      expect(entries.length, equals(2));
      expect(entries[0].start.inSeconds, equals(1));
      expect(entries[0].end.inSeconds, equals(4));
      expect(entries[0].text, contains('Hello'));
      expect(entries[1].text, contains('subtitle test'));
    });

    test('parses VTT format correctly', () {
      const vtt = '''WEBVTT

00:00:01.000 --> 00:00:04.000
Hello from VTT

00:00:05.000 --> 00:00:08.000
Second entry
''';
      final entries = SubtitleService.parse(vtt);
      expect(entries.length, equals(2));
      expect(entries[0].start.inSeconds, equals(1));
      expect(entries[0].text, contains('Hello from VTT'));
    });

    test('getActiveEntry returns correct entry at given position', () {
      final entries = [
        const SubtitleEntry(start: Duration(seconds: 1), end: Duration(seconds: 4), text: 'First'),
        const SubtitleEntry(start: Duration(seconds: 5), end: Duration(seconds: 8), text: 'Second'),
      ];

      expect(SubtitleService.getActiveEntry(entries, const Duration(seconds: 0)), isNull);
      expect(SubtitleService.getActiveEntry(entries, const Duration(seconds: 2))?.text, equals('First'));
      expect(SubtitleService.getActiveEntry(entries, const Duration(seconds: 6))?.text, equals('Second'));
      expect(SubtitleService.getActiveEntry(entries, const Duration(seconds: 10)), isNull);
    });

    test('returns empty list for invalid content', () {
      expect(SubtitleService.parse('garbage content'), isEmpty);
      expect(SubtitleService.parse(''), isEmpty);
    });
  });
}
