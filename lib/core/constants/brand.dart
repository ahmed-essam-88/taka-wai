import 'package:flutter/material.dart';

class Brand {
  static const navy = Color(0xFF101B35);
  static const blue = Color(0xFF2979FF);
  static const sky = Color(0xFF64B5F6);
  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF4F7FC);
  static const green = Color(0xFF21B573);
  static const orange = Color(0xFFFFB547);
  static const red = Color(0xFFEF5350);

  static const gradient = LinearGradient(
    colors: [navy, Color(0xFF1B3A8A), blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
