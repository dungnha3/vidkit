// ignore_for_file: prefer_const_constructors

import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/models/extract_format.dart';

void main() {
  group('ExtractFormat', () {
    group('fromJson', () {
      test('parses all fields correctly from complete JSON', () {
        // Arrange
        final json = {
          'quality': '1080p',
          'ext': 'mp4',
          'url': 'https://cdn.example.com/video.mp4',
          'size': 50000000,
          'isHLS': false,
          'replayHeaders': {'Referer': 'https://example.com'},
        };

        // Act
        final format = ExtractFormat.fromJson(json);

        // Assert
        expect(format.quality, '1080p');
        expect(format.ext, 'mp4');
        expect(format.url, 'https://cdn.example.com/video.mp4');
        expect(format.size, 50000000);
        expect(format.isHLS, isFalse);
        expect(format.replayHeaders, {'Referer': 'https://example.com'});
      });

      test('uses defaults when optional fields are absent', () {
        // Arrange – minimum required fields
        final json = {
          'url': 'https://cdn.example.com/stream.mp4',
        };

        // Act
        final format = ExtractFormat.fromJson(json);

        // Assert defaults
        expect(format.quality, 'source');
        expect(format.ext, 'mp4');
        expect(format.size, isNull);
        expect(format.isHLS, isFalse);
        expect(format.replayHeaders, isNull);
      });

      test('parses HLS flag correctly', () {
        final json = {
          'quality': '720p',
          'ext': 'm3u8',
          'url': 'https://cdn.example.com/stream.m3u8',
          'isHLS': true,
        };
        final format = ExtractFormat.fromJson(json);
        expect(format.isHLS, isTrue);
        expect(format.ext, 'm3u8');
      });
    });
  });

  group('ExtractResult', () {
    test('isComplete returns true when formats list is non-empty', () {
      // Arrange
      final result = ExtractResult(
        formats: [
          ExtractFormat(quality: '720p', ext: 'mp4', url: 'https://cdn.example.com/v.mp4'),
        ],
      );

      // Act + Assert
      expect(result.isComplete, isTrue);
      expect(result.isFailed, isFalse);
    });

    test('isComplete returns false for empty formats list', () {
      const result = ExtractResult(formats: []);
      expect(result.isComplete, isFalse);
    });

    test('isComplete returns false when formats is null', () {
      const result = ExtractResult();
      expect(result.isComplete, isFalse);
    });

    test('isFailed returns true when error is set', () {
      const result = ExtractResult(error: 'Network timeout');
      expect(result.isFailed, isTrue);
      expect(result.isComplete, isFalse);
    });

    test('isFailed returns false when no error', () {
      const result = ExtractResult(jobId: 'job_abc');
      expect(result.isFailed, isFalse);
    });
  });
}
