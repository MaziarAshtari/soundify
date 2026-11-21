const String _latinDigits = '0123456789';
const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';
const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String toPersianDigits(String input) {
  final buffer = StringBuffer();
  for (final char in input.split('')) {
    final index = _latinDigits.indexOf(char);
    buffer.write(index >= 0 ? _persianDigits[index] : char);
  }
  return buffer.toString();
}

String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final char in input.split('')) {
    final persian = _persianDigits.indexOf(char);
    final arabic = _arabicDigits.indexOf(char);
    if (persian >= 0) {
      buffer.write(_latinDigits[persian]);
    } else if (arabic >= 0) {
      buffer.write(_latinDigits[arabic]);
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

String formatDuration(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60);
  final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
  final text = hours > 0 ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds' : '$minutes:$seconds';
  return toPersianDigits(text);
}

String formatSeconds(int seconds) => formatDuration(Duration(seconds: seconds));

String formatCount(int value) => toPersianDigits(value.toString());
