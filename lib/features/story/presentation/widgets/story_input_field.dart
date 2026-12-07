import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Textarea cerita diri dengan penghitung karakter dan validasi panjang.
class StoryInputField extends StatelessWidget {
  const StoryInputField({
    super.key,
    required this.controller,
    this.minLength = minStoryLength,
    this.maxLength = maxStoryLength,
    this.enabled = true,
    this.onChanged,
  });

  static const int minStoryLength = 50;
  static const int maxStoryLength = 2000;

  final TextEditingController controller;
  final int minLength;
  final int maxLength;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  /// Validasi isi cerita. Dipakai juga oleh test agar aturan tidak terduplikasi.
  static String? validate(
    String? value, {
    int minLength = minStoryLength,
    int maxLength = maxStoryLength,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Cerita tidak boleh kosong';
    }
    if (text.runes.length < minLength) {
      final remaining = minLength - text.runes.length;
      return 'Tulis minimal $minLength karakter (kurang $remaining karakter)';
    }
    if (_storedLength(text) > maxLength) {
      return 'Cerita maksimal $maxLength karakter';
    }
    return null;
  }

  // Go escapes these characters before checking the stored Unicode length.
  static int _storedLength(String text) =>
      text.runes.length +
      RegExp(r'''[&<>"']''')
          .allMatches(text)
          .fold(
            0,
            (extra, match) => extra + ('<>'.contains(match[0]!) ? 3 : 4),
          );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: controller,
          enabled: enabled,
          minLines: 8,
          maxLines: 14,
          maxLength: maxLength,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          onChanged: onChanged,
          validator: (value) =>
              validate(value, minLength: minLength, maxLength: maxLength),
          style: GoogleFonts.sen(
            fontSize: 14,
            height: 1.6,
            color: colors.onSurface,
          ),
          decoration: InputDecoration(
            hintText:
                'Contoh: Saya suka mengotak-atik tampilan aplikasi dan sering '
                'membuat prototipe di Figma. Saat menemui masalah, saya '
                'memecahnya menjadi langkah kecil lalu mencoba satu per satu...',
            hintStyle: GoogleFonts.sen(
              fontSize: 13.5,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
            filled: true,
            fillColor: colors.surface,
            counterText: '',
            contentPadding: const EdgeInsets.all(16),
            border: _border(colors.outline),
            enabledBorder: _border(colors.outline),
            focusedBorder: _border(colors.primary, 1.5),
            errorBorder: _border(colors.error),
            focusedErrorBorder: _border(colors.error, 1.5),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final text = value.text.trim();
            final rawLength = text.runes.length;
            final length = _storedLength(text);
            final isTooShort = rawLength < minLength;
            final isTooLong = length > maxLength;
            final isNearLimit = length >= (maxLength * 0.95).round();

            final Color counterColor;
            if (isTooLong) {
              counterColor = colors.error;
            } else if (isNearLimit) {
              counterColor = isDark
                  ? const Color(0xFFFCD34D)
                  : const Color(0xFF92400E);
            } else if (isTooShort) {
              counterColor = colors.onSurfaceVariant;
            } else {
              counterColor = colors.tertiary;
            }

            return Row(
              children: [
                Icon(
                  isTooShort || isTooLong
                      ? Icons.info_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 14,
                  color: counterColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isTooLong
                        ? 'Cerita melebihi batas penyimpanan.'
                        : isTooShort
                        ? 'Minimal $minLength karakter · kurang '
                              '${minLength - rawLength} lagi'
                        : 'Ceritamu sudah cukup panjang untuk dianalisis',
                    style: GoogleFonts.sen(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: counterColor,
                    ),
                  ),
                ),
                Text(
                  '$length/$maxLength',
                  style: GoogleFonts.sen(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: counterColor,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
