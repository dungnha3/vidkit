import 'dart:io';

/// A single subtitle entry with start/end time and text.
class SubtitleEntry {
  final Duration start;
  final Duration end;
  final String text;

  const SubtitleEntry({
    required this.start,
    required this.end,
    required this.text,
  });
}

/// Service to parse .srt and .vtt subtitle files.
class SubtitleService {
  /// Parse a subtitle file (.srt or .vtt) and return a list of entries.
  static Future<List<SubtitleEntry>> parseFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return [];
    final content = await file.readAsString();
    return parse(content);
  }

  /// Parse subtitle text content.
  static List<SubtitleEntry> parse(String content) {
    final lines = content.split('\n');
    final entries = <SubtitleEntry>[];
    int i = 0;

    // Skip VTT header
    if (lines.isNotEmpty && lines[0].trim().startsWith('WEBVTT')) {
      i = 1;
    }

    while (i < lines.length) {
      // Skip empty lines and sequence numbers
      var line = lines[i].trim();
      if (line.isEmpty || _isNumeric(line)) {
        i++;
        continue;
      }

      // Check for timecode line
      final timeMatch = _timeRegex.firstMatch(line);
      if (timeMatch == null) {
        i++;
        continue;
      }

      final start = _parseTime(timeMatch.group(1)!);
      final end = _parseTime(timeMatch.group(6)!);

      i++;

      // Collect text lines until the next empty line or EOF
      final textLines = <String>[];
      while (i < lines.length) {
        final textLine = lines[i].trim();
        if (textLine.isEmpty) break;
        // Skip inline notes & styling in VTT
        if (textLine.startsWith('NOTE ') || textLine.startsWith('STYLE')) {
          i++;
          continue;
        }
        textLines.add(textLine.replaceAll(RegExp(r'<[^>]*>'), '')); // strip HTML tags
        i++;
      }

      if (textLines.isNotEmpty) {
        entries.add(SubtitleEntry(
          start: start,
          end: end,
          text: textLines.join(' '),
        ));
      }
      i++;
    }

    return entries;
  }

  /// Get the active subtitle entry at a given position.
  static SubtitleEntry? getActiveEntry(
      List<SubtitleEntry> subtitles, Duration position) {
    for (final entry in subtitles) {
      if (position >= entry.start && position <= entry.end) {
        return entry;
      }
    }
    return null;
  }

  // --- Private helpers ---

  static final _timeRegex = RegExp(
    r'((\d{2}):(\d{2}):(\d{2})[.,](\d{3}))\s*-->\s*((\d{2}):(\d{2}):(\d{2})[.,](\d{3}))',
  );

  static Duration _parseTime(String time) {
    // Strip fractional seconds: "01.000" -> "01","000"
    final cleaned = time.replaceAll(',', '.');
    final parts = cleaned.split(RegExp(r'[:.]'));
    if (parts.length >= 3) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      final s = int.tryParse(parts[2]) ?? 0;
      final ms = parts.length > 3 ? int.tryParse(parts[3].padRight(3, '0').substring(0, 3)) ?? 0 : 0;
      return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
    }
    return Duration.zero;
  }

  static bool _isNumeric(String s) => int.tryParse(s) != null;
}
