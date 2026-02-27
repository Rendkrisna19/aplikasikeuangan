import 'dart:convert';
import 'dart:ui'; // Wajib untuk Scroll Behavior
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../theme/app_theme.dart';

class HomeTab extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String uid;

  const HomeTab({super.key, required this.userData, required this.uid});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _isSaldoVisible = true; // State untuk sembunyikan saldo

  String formatRupiah(num amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  String formatDate(Timestamp timestamp) {
    return DateFormat('dd MMM, HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: Column(
        children: [
          // ==============================
          // 1. HEADER & SALDO CARD
          // ==============================
          Container(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryGreen, AppColors.darkGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
            child: Column(
              children: [
                // Top Bar (Nama & Foto)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Selamat Pagi,",
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            widget.userData['nama'] ?? 'Siswa',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage:
                          (widget.userData['photo_base64'] != null &&
                              widget.userData['photo_base64'] != "")
                          ? MemoryImage(
                              base64Decode(widget.userData['photo_base64']),
                            )
                          : null,
                      child:
                          (widget.userData['photo_base64'] == null ||
                              widget.userData['photo_base64'] == "")
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // BANKING STYLE CARD (Saldo)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Total Tabungan",
                            style: GoogleFonts.poppins(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                          // Tombol Mata (Hide/Show)
                          InkWell(
                            onTap: () => setState(
                              () => _isSaldoVisible = !_isSaldoVisible,
                            ),
                            child: Icon(
                              _isSaldoVisible
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.primaryGreen,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Nominal Saldo
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _isSaldoVisible
                              ? formatRupiah(
                                  widget.userData['current_balance'] ?? 0,
                                )
                              : "Rp •••••••••", // Mode Sensor
                          style: GoogleFonts.poppins(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textBlack,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Garis Putus-putus
                      const Divider(
                        color: Colors.grey,
                        thickness: 0.5,
                        height: 1,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_user,
                            size: 16,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Akun Terverifikasi",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ==============================
          // 2. MENU CEPAT (GRID)
          // ==============================
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickMenu(Icons.add_circle, "Setor", Colors.green),
                _buildQuickMenu(Icons.remove_circle, "Tarik", Colors.orange),
                _buildQuickMenu(Icons.history, "History", Colors.blue),
                _buildQuickMenu(Icons.qr_code_scanner, "Scan", Colors.purple),
              ],
            ),
          ),

          // ==============================
          // 3. BANNER POSTER (SLIDER) - MODIFIKASI FULL DISINI
          // ==============================
          ScrollConfiguration(
            behavior: AppScrollBehavior(), // Mengaktifkan geser pakai mouse
            child: Container(
              height: 160, // Tinggi Banner
              margin: const EdgeInsets.symmetric(vertical: 10),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  
                  // --- POSTER 1 ---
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

                  const SizedBox(width: 16), // Jarak antar poster

                  // --- POSTER 2 ---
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
                ],
              ),
            ),
          ),

          // ==============================
          // 4. TRANSAKSI TERAKHIR
          // ==============================
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Transaksi Terakhir",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Lihat Semua",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('transactions')
                      .where('student_id', isEqualTo: widget.uid)
                      .orderBy('timestamp', descending: true)
                      .limit(5)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return _buildErrorState();
                    if (snapshot.connectionState == ConnectionState.waiting)
                      return const Center(child: CircularProgressIndicator());
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                      return const Center(child: Text("Belum ada transaksi"));

                    return Column(
                      children: snapshot.data!.docs.map((doc) {
                        var tx = doc.data() as Map<String, dynamic>;
                        bool isDeposit = tx['type'] == 'deposit';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade100),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isDeposit
                                      ? AppColors.lightGreen
                                      : AppColors.lightOrange,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isDeposit
                                      ? Icons.arrow_downward
                                      : Icons.arrow_upward,
                                  color: isDeposit
                                      ? AppColors.primaryGreen
                                      : AppColors.accentOrange,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isDeposit ? "Uang Masuk" : "Uang Keluar",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      formatDate(tx['timestamp']),
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                (isDeposit ? "+ " : "- ") +
                                    formatRupiah(tx['amount']),
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  color: isDeposit
                                      ? AppColors.primaryGreen
                                      : AppColors.accentOrange,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  // --- WIDGET HELPER ---
  Widget _buildQuickMenu(IconData icon, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Eror Index Firebase. Cek Console!",
              style: TextStyle(color: Colors.red.shade900, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // Widget Error Poster (Fallback jika gambar tidak ada)
  Widget _buildErrorPoster(String path) {
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.broken_image, color: Colors.orange, size: 40),
          const SizedBox(height: 8),
          const Text("Gambar Tidak Ditemukan", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Text(path, style: const TextStyle(fontSize: 10)),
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