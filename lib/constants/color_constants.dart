import 'package:flutter/material.dart';

class ColorConstants {
  // Primary: Sage Green (Growth, Harmony)
  static const primaryColor = Color(0xFF7CB342);

  // Secondary: Soft Teal (Calm, Stability)
  static const secondaryColor = Color(0xFF4DB6AC);

  // Background: Cream/Off-White (Warmth, less harsh than white)
  static const backgroundColor = Color(0xFFFAFAFA);

  // Text: Charcoal Grey (Softer than pure black)
  static const textColor = Color(0xFF37474F);

  // Accent: Muted Coral (For buttons/alerts, but gentle)
  static const accentColor = Color(0xFFFF8A65);

  // Grey for inactive items
  static const greyColor = Color(0xFFB0BEC5);
  static const greyColor2 = Color(0xFFE8EAF6);

  // --- THE MAGICAL FIX ---
  // This line maps the old "themeColor" to your new Green color!
  static const themeColor = primaryColor;
}
