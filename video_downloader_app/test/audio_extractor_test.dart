import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/audio_extractor.dart';

void main() {
  group('AudioExtractor.outputPathFor', () {
    test('replaces video extension with .m4a', () {
      expect(
        AudioExtractor.outputPathFor('/storage/videos/clip.mp4'),
        '/storage/videos/clip.m4a',
      );
      expect(
        AudioExtractor.outputPathFor('/storage/videos/clip.webm'),
        '/storage/videos/clip.m4a',
      );
    });

    test('appends .m4a when file has no extension', () {
      expect(
        AudioExtractor.outputPathFor('/storage/videos/clip'),
        '/storage/videos/clip.m4a',
      );
    });

    test('handles dots in directory names', () {
      expect(
        AudioExtractor.outputPathFor('/storage/v1.2/clip.mp4'),
        '/storage/v1.2/clip.m4a',
      );
    });

    test('supports mp3 output format', () {
      expect(
        AudioExtractor.outputPathFor('/a/clip.mp4', format: 'mp3'),
        '/a/clip.mp3',
      );
    });
  });

  group('AudioExtractor.buildCommand', () {
    test('m4a uses stream copy (no re-encode)', () {
      final cmd = AudioExtractor.buildCommand('/a/in.mp4', '/a/out.m4a');
      expect(cmd, contains('-i "/a/in.mp4"'));
      expect(cmd, contains('-vn'));
      expect(cmd, contains('-acodec copy'));
      expect(cmd, contains('"/a/out.m4a"'));
    });

    test('mp3 re-encodes with libmp3lame', () {
      final cmd = AudioExtractor.buildCommand('/a/in.mp4', '/a/out.mp3');
      expect(cmd, contains('-acodec libmp3lame'));
      expect(cmd, isNot(contains('-acodec copy')));
    });

    test('overwrites existing output', () {
      final cmd = AudioExtractor.buildCommand('/a/in.mp4', '/a/out.m4a');
      expect(cmd, startsWith('-y '));
    });
  });
}
