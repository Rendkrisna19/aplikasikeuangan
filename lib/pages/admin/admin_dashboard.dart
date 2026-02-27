import 'dart:ui'; // Wajib untuk scroll behavior
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../login_page.dart';
import 'student_data_page.dart';
import 'transaction_page.dart';
import 'report_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  bool _isSaldoVisible = true; // Fitur Hide Saldo

  // --- LOGIC LOGOUT ---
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

  // --- FORMATTER ---
  String formatRupiah(num amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  String formatDate(Timestamp timestamp) {
    return DateFormat('dd MMM, HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    // List Halaman
    final List<Widget> pages = [
      _buildHomeContent(),     // Halaman 0: Dashboard Utama (Realtime)
      const StudentDataPage(), // Halaman 1: Siswa
      const TransactionPage(), // Halaman 2: Transaksi
      const ReportPage(),      // Halaman 3: Laporan
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      
      // BODY EXTEND agar nav bar melayang cantik
      extendBody: true,
      body: pages[_selectedIndex],

      // CUSTOM FLOATING NAVIGATION BAR
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryGreen, // Warna Admin
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(0, Icons.home_rounded, "Home"),
            _buildNavItem(1, Icons.people_rounded, "Siswa"),
            _buildNavItem(2, Icons.swap_horiz_rounded, "Trans."),
            _buildNavItem(3, Icons.description_rounded, "Laporan"),
          ],
        ),
      ),
    );
  }

  // --- NAV ITEM ---
  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: isSelected 
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10) 
            : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            if (isSelected) 
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(label, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // KONTEN DASHBOARD UTAMA (Full Realtime & Banking Style)
  // ===========================================================================
  Widget _buildHomeContent() {
    return StreamBuilder<QuerySnapshot>(
      // Stream 1: Ambil SEMUA data siswa untuk hitung total saldo sekolah
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'siswa').snapshots(),
      builder: (context, userSnapshot) {
        
        // Hitung Total Uang yang dipegang sekolah
        int totalDanaSekolah = 0;
        int totalSiswa = 0;

        if (userSnapshot.hasData) {
          totalSiswa = userSnapshot.data!.docs.length;
          for (var doc in userSnapshot.data!.docs) {
            totalDanaSekolah += (doc['current_balance'] ?? 0) as int;
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 120),
          child: Column(
            children: [
              // --- 1. HEADER & SALDO CARD ---
              Container(
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primaryGreen, AppColors.darkGreen],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
                ),
                child: Column(
                  children: [
                    // Top Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Selamat Datang,", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14)),
                            Text("Admin Sekolah", style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout),
                        )
                      ],
                    ),
                    const SizedBox(height: 30),

                    // BANKING STYLE CARD (Saldo Sekolah)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Total Dana Kelolaan", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 14)),
                              InkWell(
                                onTap: () => setState(() => _isSaldoVisible = !_isSaldoVisible),
                                child: Icon(
                                  _isSaldoVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: AppColors.primaryGreen, size: 20,
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Nominal Realtime
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _isSaldoVisible ? formatRupiah(totalDanaSekolah) : "Rp ••••••••••",
                              style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.bold, color: AppColors.textBlack),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Divider(height: 1, thickness: 0.5),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.people, size: 16, color: Colors.green),
                              const SizedBox(width: 6),
                              Text("$totalSiswa Siswa Aktif Menabung", style: GoogleFonts.poppins(fontSize: 12, color: Colors.green)),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- 2. BANNER POSTER (SLIDER CURSOR/TOUCH) ---
              ScrollConfiguration(
                behavior: AppScrollBehavior(), // Mengaktifkan geser pakai mouse
                child: Container(
                  height: 160,
                  margin: const EdgeInsets.symmetric(vertical: 20),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    children: [
                      
                      // --- POSTER 1 (poster.png) ---
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/images/poster.png', 
                          width: 300,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildErrorPoster("assets/images/poster.png");
                          },
                        ),
                      ),

                      const SizedBox(width: 16), // Jarak antar poster

                      // --- POSTER 2 (poster1.png) ---
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/images/poster1.png', 
                          width: 300,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildErrorPoster("assets/images/poster1.png");
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // --- 3. MENU CEPAT ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildMenuCard(icon: Icons.add_circle_outline, label: "Setor\nTunai", color: AppColors.primaryGreen, onTap: () => setState(() => _selectedIndex = 2)),
                        _buildMenuCard(icon: Icons.remove_circle_outline, label: "Tarik\nTunai", color: AppColors.accentOrange, onTap: () => setState(() => _selectedIndex = 2)),
                        _buildMenuCard(icon: Icons.people_outline, label: "Data\nSiswa", color: Colors.blueAccent, onTap: () => setState(() => _selectedIndex = 1)),
                        _buildMenuCard(icon: Icons.print, label: "Cetak\nLaporan", color: Colors.purpleAccent, onTap: () => setState(() => _selectedIndex = 3)),
                      ],
                    ),
                  ],
                ),
              ),

              // --- 4. TRANSAKSI TERAKHIR (REALTIME) ---
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Aktivitas Terbaru", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
                        Text("Lihat Semua", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // STREAM BUILDER UNTUK LIST TRANSAKSI
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('transactions')
                          .orderBy('timestamp', descending: true)
                          .limit(5)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Text("Belum ada transaksi.");

                        return Column(
                          children: snapshot.data!.docs.map((doc) {
                            var data = doc.data() as Map<String, dynamic>;
                            bool isDeposit = data['type'] == 'deposit';
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isDeposit ? Colors.green.shade50 : Colors.orange.shade50,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
                                      color: isDeposit ? Colors.green : Colors.orange,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(data['student_name'] ?? 'Siswa', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                                        Text(isDeposit ? "Setoran Tabungan" : "Penarikan Dana", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        (isDeposit ? "+ " : "- ") + formatRupiah(data['amount']),
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.bold, 
                                          color: isDeposit ? AppColors.primaryGreen : AppColors.accentOrange,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(formatDate(data['timestamp']), style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Widget Menu Grid
  Widget _buildMenuCard({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 60, width: 60,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textBlack)),
        ],
      ),
    );
  }

  // Widget Error Poster (Fallback)
  Widget _buildErrorPoster(String path) {
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[400]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.broken_image, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          Text("Gambar Tidak Ditemukan", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
          Text(path, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }
}

// Class agar ListView bisa digeser pakai mouse (drag) di Web/Desktop
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
  };
}