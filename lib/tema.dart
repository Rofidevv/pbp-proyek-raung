import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Hijau papan tulis "Pelat Ruang"; semua pasangan teks/latar sudah diukur ≥ 4.5.
FThemeData temaLaporFas(Brightness b) {
  final gelap = b == Brightness.dark;
  // Touch: Android/iOS, termasuk web di HP; desktop: Windows dan web di laptop.
  final touch = const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.fuchsia}.contains(defaultTargetPlatform);
  final colors = (gelap ? FColors.neutralDark : FColors.neutralLight).copyWith(
    background: Color(gelap ? 0xFF0F1A17 : 0xFFF5F8F6),
    foreground: Color(gelap ? 0xFFE6EFEB : 0xFF17231F),
    primary: Color(gelap ? 0xFF8FD5BA : 0xFF1E5B4A),
    primaryForeground: Color(gelap ? 0xFF0B2E24 : 0xFFFFFFFF),
    secondary: Color(gelap ? 0xFF24443A : 0xFFD7EDE4),
    secondaryForeground: Color(gelap ? 0xFFD7EDE4 : 0xFF14463A),
    muted: Color(gelap ? 0xFF1E302A : 0xFFEAF1EE),
    mutedForeground: Color(gelap ? 0xFF9DB0A9 : 0xFF5A6B65),
    error: Color(gelap ? 0xFFFFDAD6 : 0xFF93000A),
    errorForeground: Color(gelap ? 0xFF93000A : 0xFFFFFFFF),
    destructive: Color(gelap ? 0xFFFFDAD6 : 0xFF93000A),
    destructiveForeground: Color(gelap ? 0xFF93000A : 0xFFFFFFFF),
    card: Color(gelap ? 0xFF172521 : 0xFFFFFFFF),
    border: Color(gelap ? 0xFF26362F : 0xFFDCE5E1),
  );
  final huruf = FTypeface.inherit(colors: colors, touch: touch, fontFamily: 'Plus Jakarta Sans');
  return FThemeData(colors: colors, touch: touch, typography: FTypography(display: huruf, body: huruf));
}

bool gelap(BuildContext context) => context.theme.colors.brightness == Brightness.dark;

/// Warna blok pelat ruang, teks gedung/jadwal, dan kode ruang ("kapur").
({Color latar, Color teks, Color kode}) warnaPelat(BuildContext context) => gelap(context)
    ? (latar: const Color(0xFF24443A), teks: const Color(0xFFB8D9CC), kode: const Color(0xFFD7EDE4))
    : (latar: const Color(0xFF1E5B4A), teks: const Color(0xFFD7EDE4), kode: const Color(0xFFF3E9C8));
