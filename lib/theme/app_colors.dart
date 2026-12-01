import 'package:flutter/material.dart';

/// App colours for light and dark mode.
///
/// Every colour is a getter that returns the light or the dark value, so the
/// screens keep using names like `AppColors.dashboardBg`. Switching [dark]
/// (done by ThemeController) changes all of them at once.
class AppColors {
  AppColors._();

  /// True while dark mode is on. Set by ThemeController.
  static bool dark = false;

  static Color _pick(int light, int darkValue) => Color(dark ? darkValue : light);

  // --- Brand greens --------------------------------------------------------

  /// Fill for buttons, selected chips and progress bars.
  static Color get forest => _pick(0xFF1B4430, 0xFF2E7050);

  /// Background of the dark green page headers.
  static Color get header => _pick(0xFF1B4430, 0xFF12301F);

  /// Active tab colour in the bottom bar and other green text/icons.
  static Color get accent => _pick(0xFF1B4430, 0xFF7FD0A8);

  static Color get mint => const Color(0xFF6FD4A0); // small labels on headers
  static Color get liveDot => const Color(0xFF4ADE80);
  static Color get iconGreen => _pick(0xFF3E8F66, 0xFF5BBF8C);

  // --- Sign in / create account background --------------------------------

  static Color get bgTop => _pick(0xFF3A8D68, 0xFF1F5B44);
  static Color get bgMid => _pick(0xFF184A33, 0xFF0F2B1D);
  static Color get bgBottom => _pick(0xFF0C2218, 0xFF06120C);
  static Color get card => _pick(0xFFF4F4F4, 0xFF16201B);

  // --- Surfaces ------------------------------------------------------------

  /// Page background.
  static Color get dashboardBg => _pick(0xFFF8F7F2, 0xFF0D1410);

  /// Cards, list containers and white buttons.
  static Color get surface => _pick(0xFFFFFFFF, 0xFF16201B);

  static Color get divider => _pick(0xFFE6E6E0, 0xFF26332C);
  static Color get fieldFill => _pick(0xFFEBFCF0, 0xFF1D2B24);
  static Color get fieldBorder => _pick(0xFFCDE6D5, 0xFF32463B);

  // --- Text ----------------------------------------------------------------

  /// Main text (was black87 in light mode).
  static Color get text => _pick(0xDD000000, 0xFFE7EFE9);

  /// Secondary text (was black54 in light mode).
  static Color get text2 => _pick(0x8A000000, 0xFFB5C3BA);

  static Color get label => _pick(0xFF6B7770, 0xFF9DADA4);
  static Color get muted => _pick(0xFF7A847E, 0xFF93A39A);
  static Color get hint => _pick(0xFF9AA6A0, 0xFF6F8077);
  static Color get error => _pick(0xFFC0392B, 0xFFE5675A);

  // --- Colour helper -------------------------------------------------------

  /// Turns a light-mode colour into a good dark-mode one.
  /// Light pastel backgrounds become deep tints, and darker accent colours
  /// (text, bars, icons) become brighter. Does nothing in light mode.
  static Color adapt(Color c) {
    if (!dark) return c;
    final hsl = HSLColor.fromColor(c);
    if (c.computeLuminance() > 0.5) {
      return hsl
          .withLightness(0.17)
          .withSaturation((hsl.saturation * 0.5).clamp(0.0, 1.0))
          .toColor();
    }
    return hsl
        .withLightness(hsl.lightness < 0.64 ? 0.64 : hsl.lightness)
        .toColor();
  }
}
