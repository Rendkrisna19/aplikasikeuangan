import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'admin/admin_dashboard.dart';
import 'student/student_dashboard.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _isObscure = true;

  // --- LOGIKA LOGIN (TIDAK BERUBAH) ---
  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email dan Password harus diisi!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Login ke Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      String uid = userCredential.user!.uid;
      String userEmail = userCredential.user!.email!;

      // 2. Cek Role di Database
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();

      String role = 'siswa'; 

      if (userDoc.exists) {
        role = userDoc.get('role');
      } else {
        var querySiswa = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: userEmail)
            .limit(1)
            .get();

        if (querySiswa.docs.isNotEmpty) {
           role = 'siswa';
        } else {
           throw "Data profil user tidak ditemukan di database.";
        }
      }

      // 3. Navigasi
      if (mounted) {
        if (role == 'admin') {
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: AppColors.primaryGreen, content: Text("Login Berhasil sebagai GURU")),
          );
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminDashboard()));
        
        } else if (role == 'siswa') {
           if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(backgroundColor: Colors.blueAccent, content: Text("Login Berhasil! Halo Siswa.")),
            );
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const StudentDashboard()));
           }
        }
      }

    } on FirebaseAuthException catch (e) {
      String message = "Terjadi kesalahan.";
      if (e.code == 'user-not-found') message = "Email tidak terdaftar.";
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') message = "Password salah.";
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text(message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text("Error: ${e.toString()}")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ukuran Layar
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.primaryGreen, // Warna dasar background (untuk safe area)
      body: SingleChildScrollView(
        // Menggunakan SizedBox height agar konten memenuhi layar (fix ruang kosong)
        child: SizedBox(
          height: size.height,
          child: Stack(
            children: [
              // ============================================
              // 1. HEADER IMAGE & LOGO (BAGIAN ATAS)
              // ============================================
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: size.height * 0.45, // Mengambil 45% layar atas
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Gambar Background
                    Image.asset(
                      'assets/images/poster1.png', 
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(color: AppColors.primaryGreen), // Fallback warna
                    ),
                    // Overlay Hijau (Agar teks terbaca)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primaryGreen.withOpacity(0.8),
                            AppColors.darkGreen.withOpacity(0.9),
                          ],
                        ),
                      ),
                    ),
                    // Konten Header (Logo & Teks)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo Uang (Ganti Babi)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))
                            ]
                          ),
                          child: const Icon(
                            Icons.monetization_on_rounded, // Ikon Uang
                            size: 50, 
                            color: AppColors.primaryGreen
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "SD NEGERI 2 JEUMPA", 
                          style: GoogleFonts.poppins(
                            fontSize: 24, 
                            fontWeight: FontWeight.w900, 
                            color: Colors.white,
                            letterSpacing: 1.0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          "Sistem Informasi Tabungan Siswa", 
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ============================================
              // 2. FORM LOGIN (KARTU PUTIH BAWAH)
              // ============================================
              Positioned(
                top: size.height * 0.40, // Mulai dari 40% layar
                left: 0,
                right: 0,
                bottom: 0, // Sampai bawah mentok
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.backgroundWhite,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 50, height: 5,
                          decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 30),
                      
                      Text("Silakan Login", style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textBlack)),
                      const SizedBox(height: 8),
                      Text("Masuk menggunakan akun yang telah didaftarkan sekolah.", style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textGrey)),
                      
                      const SizedBox(height: 30),

                      // Input Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: GoogleFonts.poppins(),
                        decoration: InputDecoration(
                          labelText: "Email / NIS",
                          hintText: "Contoh: 123456",
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true, fillColor: Colors.grey[50],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Input Password
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _isObscure,
                        style: GoogleFonts.poppins(),
                        decoration: InputDecoration(
                          labelText: "Password",
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_isObscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _isObscure = !_isObscure),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true, fillColor: Colors.grey[50],
                        ),
                      ),
                      
                      const SizedBox(height: 30),

                      // Tombol Login
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentOrange,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 5,
                            shadowColor: AppColors.accentOrange.withOpacity(0.4),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text("MASUK SEKARANG", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),

                      const Spacer(), // Dorong footer ke paling bawah
                      Center(child: Text("Versi Aplikasi 1.0.0", style: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 12))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}