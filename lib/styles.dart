// lib/styles.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AIPColors {
  static const Color softBlue = Color(0xFFCADFF3);
  static const Color lavender = Color(0xFFD6CFF7);
  static const Color gentleGreen = Color(0xFFBEE7D4);
  static const Color deepBackground = Color(0xFF0B2230);
}

final TextStyle aipTitle = GoogleFonts.inter(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  color: Colors.white,
);

final TextStyle aipSubtitle = GoogleFonts.inter(
  fontSize: 12,
  fontWeight: FontWeight.w400,
  color: Colors.white70,
);

final TextStyle messageText = GoogleFonts.inter(
  fontSize: 15,
  color: Colors.white.withOpacity(0.92),
  height: 1.4,
);
