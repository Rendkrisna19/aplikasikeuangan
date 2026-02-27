import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File otomatis dari flutterfire configure
import 'theme/app_theme.dart'; // Import file tema
import 'pages/login_page.dart'; // IMPORT PENTING: Panggil file Login Page

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tabungan Siswa',
      
      // Menggunakan Tema Hijau-Orange yang sudah disetup
      theme: appTheme(), 
      
      // UBAH BAGIAN INI:
      // Arahkan langsung ke LoginPage sebagai halaman pertama
      home: const LoginPage(),
    );
  }
}