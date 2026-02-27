import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../theme/app_theme.dart';

class AnalyticsTab extends StatefulWidget {
  final String uid;
  const AnalyticsTab({super.key, required this.uid});

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  int touchedIndex = -1; // -1 Artinya tidak ada yang disentuh

  String formatRupiah(num amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Text("Statistik Keuangan", style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textBlack)),
              Text("Pantau arus kas tabunganmu", style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
              const SizedBox(height: 24),

              // STREAM BUILDER
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('transactions')
                    .where('student_id', isEqualTo: widget.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  // Loading State
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()));
                  }
                  
                  // Empty State
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState();
                  }

                  // --- LOGIC HITUNG TOTAL ---
                  double totalMasuk = 0;
                  double totalKeluar = 0;

                  for (var doc in snapshot.data!.docs) {
                    var data = doc.data() as Map<String, dynamic>;
                    if (data['type'] == 'deposit') {
                      totalMasuk += (data['amount'] ?? 0);
                    } else {
                      totalKeluar += (data['amount'] ?? 0);
                    }
                  }

                  double totalTrans = totalMasuk + totalKeluar;
                  // Cegah error pembagian nol
                  if (totalTrans == 0) return _buildEmptyState();

                  return Column(
                    children: [
                      // 1. SUMMARY CARDS
                      Row(
                        children: [
                          _buildSummaryCard("Pemasukan", totalMasuk, AppColors.primaryGreen, Icons.arrow_downward),
                          const SizedBox(width: 16),
                          _buildSummaryCard("Penarikan", totalKeluar, AppColors.accentOrange, Icons.arrow_upward),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // 2. PIE CHART SECTION (FIXED FLICKER)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                        ),
                        child: Column(
                          children: [
                            Text("Proporsi Transaksi", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 24),
                            
                            SizedBox(
                              height: 200,
                              // Stack digunakan agar chart tidak geser saat animasi
                              child: PieChart(
                                PieChartData(
                                  // --- FIX UTAMA: LOGIKA ANTI-KEDIP ---
                                  pieTouchData: PieTouchData(
                                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                                      // 1. Jika sentuhan selesai/keluar, reset ke normal
                                      if (!event.isInterestedForInteractions ||
                                          pieTouchResponse == null ||
                                          pieTouchResponse.touchedSection == null) {
                                        if (touchedIndex != -1) {
                                          setState(() => touchedIndex = -1);
                                        }
                                        return;
                                      }
                                      
                                      // 2. Ambil Index baru
                                      final newIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;

                                      // 3. HANYA setState JIKA INDEX BERUBAH (Ini kunci anti-kedip)
                                      if (touchedIndex != newIndex) {
                                        setState(() => touchedIndex = newIndex);
                                      }
                                    },
                                  ),
                                  borderData: FlBorderData(show: false),
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 40,
                                  sections: [
                                    // IRISAN HIJAU (PEMASUKAN)
                                    PieChartSectionData(
                                      color: AppColors.primaryGreen,
                                      value: totalMasuk,
                                      title: '${((totalMasuk / totalTrans) * 100).toStringAsFixed(0)}%',
                                      // Logika Animasi Ukuran
                                      radius: touchedIndex == 0 ? 60 : 50, 
                                      titleStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    // IRISAN ORANGE (PENARIKAN)
                                    PieChartSectionData(
                                      color: AppColors.accentOrange,
                                      value: totalKeluar,
                                      title: '${((totalKeluar / totalTrans) * 100).toStringAsFixed(0)}%',
                                      radius: touchedIndex == 1 ? 60 : 50,
                                      titleStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // LEGEND
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildLegend(AppColors.primaryGreen, "Pemasukan"),
                                const SizedBox(width: 24),
                                _buildLegend(AppColors.accentOrange, "Penarikan"),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // 3. TIPS KEUANGAN
                      _buildFinancialHealthCard(totalMasuk, totalKeluar),
                      
                      const SizedBox(height: 100),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPER ---

  Widget _buildSummaryCard(String title, double amount, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(title, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700])),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatRupiah(amount),
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(text, style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 14)),
      ],
    );
  }

  Widget _buildFinancialHealthCard(double masuk, double keluar) {
    bool isHealthy = masuk >= keluar;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isHealthy 
              ? [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)] 
              : [const Color(0xFFFFEBEE), const Color(0xFFFFCDD2)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            isHealthy ? Icons.thumb_up_alt_rounded : Icons.warning_rounded,
            color: isHealthy ? Colors.green[700] : Colors.red[700],
            size: 40,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHealthy ? "Keuangan Sehat!" : "Hati-hati!",
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: isHealthy ? Colors.green[900] : Colors.red[900]),
                ),
                Text(
                  isHealthy 
                      ? "Pemasukanmu lebih besar dari pengeluaran. Pertahankan!" 
                      : "Pengeluaranmu lebih besar. Coba kurangi penarikan.",
                  style: GoogleFonts.poppins(fontSize: 12, color: isHealthy ? Colors.green[800] : Colors.red[800]),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.pie_chart_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text("Belum ada data transaksi", style: GoogleFonts.poppins(color: Colors.grey)),
        ],
      ),
    );
  }
}