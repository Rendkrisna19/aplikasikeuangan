import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../login_page.dart';

// IMPORT TAB LAINNYA DI SINI
import 'tabs/home_tab.dart';
import 'tabs/analytics_tab.dart';
import 'tabs/history_tab.dart';
import 'tabs/profile_tab.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  // --- LOGOUT ---
  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        // Loading Awal
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        // Data Tidak Ditemukan
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Data profil tidak ditemukan."),
                  TextButton(onPressed: _logout, child: const Text("Logout"))
                ],
              ),
            )
          );
        }

        // Ambil Data User Sekali untuk dilempar ke semua Tab
        var userData = snapshot.data!.data() as Map<String, dynamic>;
        
        // List Halaman (Dipisah per File)
        final List<Widget> pages = [
          HomeTab(userData: userData, uid: uid),
          AnalyticsTab(uid: uid),
          HistoryTab(uid: uid),
          ProfileTab(userData: userData, uid: uid, onLogout: _logout),
        ];

        return Scaffold(
          backgroundColor: AppColors.backgroundWhite,
          extendBody: true, // Agar navbar melayang transparan di bawah
          body: pages[_selectedIndex],
          
          // --- FLOATING DOCK NAVIGATION ---
          bottomNavigationBar: Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 5))
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(0, Icons.home_rounded, "Home"),
                _buildNavItem(1, Icons.bar_chart_rounded, "Grafik"),
                _buildNavItem(2, Icons.history_rounded, "Riwayat"),
                _buildNavItem(3, Icons.person_rounded, "Profil"),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.primaryGreen : Colors.grey, size: 24),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen))
            ]
          ],
        ),
      ),
    );
  }
}