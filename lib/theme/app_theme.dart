import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// --- PALET WARNA (Sesuai Request) ---
class AppColors {
  // Hijau Utama (Dominan - Header, Button Utama)
  // Mengambil nuansa Teal/Green modern seperti di gambar contoh
  static const Color primaryGreen = Color(0xFF00897B); 
  static const Color darkGreen = Color(0xFF00695C); // Untuk variasi gradient/teks gelap
  static const Color lightGreen = Color(0xFFE0F2F1); // Untuk background card tipis

  // Orange (Aksen - Tombol 'Order Now' di contoh / Notifikasi)
  static const Color accentOrange = Color(0xFFFF7043); 
  static const Color lightOrange = Color(0xFFFFCCBC); // Background icon kecil

  // Netral (Background & Teks)
  static const Color backgroundWhite = Color(0xFFFAFAFA); // Putih tidak menyilaukan
  static const Color pureWhite = Color(0xFFFFFFFF); // Untuk Card
  static const Color textBlack = Color(0xFF212121); // Hitam Text Utama
  static const Color textGrey = Color(0xFF757575); // Text secondary (subtitle)
}

// --- TEMA APLIKASI ---
ThemeData appTheme() {
  return ThemeData(
    useMaterial3: true, // Desain modern
    scaffoldBackgroundColor: AppColors.backgroundWhite,
    primaryColor: AppColors.primaryGreen,
    
    // Konfigurasi Font Global (Google Fonts)
    textTheme: GoogleFonts.poppinsTextTheme().apply(
      bodyColor: AppColors.textBlack,
      displayColor: AppColors.textBlack,
    ),

    // Konfigurasi Card (Biar kayak di gambar, rounded & clean)
    cardTheme: CardThemeData(
      color: AppColors.pureWhite,
      elevation: 0, // Flat look
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), // Sudut melengkung
        side: BorderSide(color: Colors.grey.shade200), // Border tipis
      ),
    ),

    // Konfigurasi Tombol Utama (Floating style)
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    ),
    
    // Konfigurasi Input Form (Biar rapi untuk input tabungan)
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
      ),
    ),
  );
}