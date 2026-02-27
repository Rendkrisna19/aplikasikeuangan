import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw; // Library PDF
import 'package:printing/printing.dart'; // Library Print
import '../../theme/app_theme.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // --- FORMATTER ---
  String formatRupiah(num amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  String formatDate(Timestamp timestamp) {
    return DateFormat('dd MMM yyyy, HH:mm').format(timestamp.toDate());
  }

  String formatDateShort(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  // ===========================================================================
  // BAGIAN 1: CETAK LAPORAN REKAPITULASI (SEMUA SISWA)
  // ===========================================================================
  Future<void> _printGeneralRecap() async {
    // 1. Ambil Data Terbaru dari Firestore
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'siswa')
        .orderBy('kelas') // Urutkan per kelas biar rapi
        .get();

    final docs = snapshot.docs;

    // 2. Buat Dokumen PDF
    final pdf = pw.Document();

    // 3. Desain Halaman PDF
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeaderPDF("LAPORAN REKAPITULASI TABUNGAN SISWA"),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              headers: ['No', 'Nama Siswa', 'NIS', 'Kelas', 'Total Saldo'],
              data: List<List<dynamic>>.generate(docs.length, (index) {
                final data = docs[index].data();
                return [
                  (index + 1).toString(),
                  data['nama'],
                  data['nis'],
                  data['kelas'],
                  formatRupiah(data['current_balance'] ?? 0),
                ];
              }),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
              rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300))),
              cellAlignment: pw.Alignment.centerLeft,
              cellAlignments: {4: pw.Alignment.centerRight}, // Kolom saldo rata kanan
            ),
            pw.SizedBox(height: 20),
            _buildFooterPDF(),
          ];
        },
      ),
    );

    // 4. Tampilkan Preview Print
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // ===========================================================================
  // BAGIAN 2: CETAK LAPORAN PERSONAL (PER SISWA)
  // ===========================================================================
  Future<void> _printStudentReport(String uid, String nama, String nis, String kelas, int currentBalance) async {
    // 1. Ambil Riwayat Transaksi Siswa Ini
    final snapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('student_id', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .get();

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            _buildHeaderPDF("LAPORAN TRANSAKSI SISWA"),
            pw.SizedBox(height: 10),
            // Info Siswa
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text("Nama : $nama", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text("NIS    : $nis"),
                  ]),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                    pw.Text("Kelas : $kelas"),
                    pw.Text("Sisa Saldo : ${formatRupiah(currentBalance)}", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                  ]),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            
            // Tabel Transaksi
            pw.Table.fromTextArray(
              headers: ['Tanggal', 'Jenis', 'Keterangan', 'Nominal'],
              data: List<List<dynamic>>.generate(snapshot.docs.length, (index) {
                final data = snapshot.docs[index].data();
                bool isDeposit = data['type'] == 'deposit';
                Timestamp time = data['timestamp'];
                
                return [
                  DateFormat('dd/MM/yy HH:mm').format(time.toDate()),
                  isDeposit ? 'Setoran' : 'Penarikan',
                  isDeposit ? 'Tabungan Masuk' : 'Pengambilan Dana',
                  isDeposit ? '+ ${formatRupiah(data['amount'])}' : '- ${formatRupiah(data['amount'])}',
                ];
              }),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
              cellAlignments: {3: pw.Alignment.centerRight},
              // Warnai teks merah jika penarikan
            ),
            pw.SizedBox(height: 20),
            _buildFooterPDF(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // --- KOMPONEN PDF (HEADER & FOOTER) ---
  pw.Widget _buildHeaderPDF(String title) {
    return pw.Column(
      children: [
        pw.Text("SD negeri 2 jeumpa", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.Text("Jl. Pendidikan No. 123, Kota Belajar", style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
        pw.Divider(thickness: 2),
        pw.SizedBox(height: 10),
        pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline)),
      ],
    );
  }

  pw.Widget _buildFooterPDF() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text("Medan, ${formatDateShort(DateTime.now())}"),
            pw.SizedBox(height: 50),
            pw.Text("( Bendahara Sekolah )", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  // ===========================================================================
  // TAMPILAN UI (FLUTTER)
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text("Laporan & Laporan", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primaryGreen,
        centerTitle: true,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentOrange,
          indicatorWeight: 4,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.poppins(),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: "Rekap Saldo"),
            Tab(text: "Riwayat Transaksi"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: REKAP SALDO (List Siswa)
          _buildRekapTab(),

          // TAB 2: RIWAYAT TRANSAKSI (List Log)
          _buildRiwayatTab(),
        ],
      ),
    );
  }

  // --- WIDGET TAB 1: REKAP ---
  Widget _buildRekapTab() {
    return Column(
      children: [
        // Header Info
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            children: [
              Text(
                "Cetak Laporan Lengkap",
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppColors.textBlack),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _printGeneralRecap,
                  icon: const Icon(Icons.print, color: Colors.white),
                  label: Text("Cetak Rekapitulasi Sekolah (PDF)", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "*Klik kartu siswa di bawah untuk mencetak laporan individu.",
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // List Siswa
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'siswa').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Belum ada data siswa."));

              var docs = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  var data = docs[index].data() as Map<String, dynamic>;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.shade50,
                        child: Text(data['nama'][0].toUpperCase(), style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(data['nama'], style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      subtitle: Text("Kelas ${data['kelas']} | NIS: ${data['nis']}"),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("Saldo", style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
                          Text(formatRupiah(data['current_balance'] ?? 0), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                        ],
                      ),
                      onTap: () {
                        // Dialog Konfirmasi Cetak Per Siswa
                        showDialog(
                          context: context, 
                          builder: (ctx) => AlertDialog(
                            title: Text("Cetak Laporan Siswa?", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                            content: Text("Anda akan mencetak riwayat transaksi milik ${data['nama']}.", style: GoogleFonts.poppins()),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _printStudentReport(
                                    docs[index].id, 
                                    data['nama'], 
                                    data['nis'], 
                                    data['kelas'], 
                                    data['current_balance'] ?? 0
                                  );
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                                child: const Text("Cetak PDF", style: TextStyle(color: Colors.white)),
                              )
                            ],
                          )
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- WIDGET TAB 2: RIWAYAT GLOBAL ---
  Widget _buildRiwayatTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('transactions')
          .orderBy('timestamp', descending: true) // Terlama di bawah
          .limit(50) // Batasi 50 transaksi terakhir agar ringan
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text("Belum ada riwayat transaksi.", style: GoogleFonts.poppins(color: Colors.grey)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            bool isDeposit = data['type'] == 'deposit';
            
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Row(
                children: [
                  // Icon Panah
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
                  const SizedBox(width: 16),
                  
                  // Detail
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['student_name'] ?? 'Siswa',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          formatDate(data['timestamp']),
                          style: GoogleFonts.poppins(color: Colors.grey, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  
                  // Nominal
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                       Text(
                        isDeposit ? "+ ${formatRupiah(data['amount'])}" : "- ${formatRupiah(data['amount'])}",
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, 
                          color: isDeposit ? AppColors.primaryGreen : AppColors.accentOrange,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        isDeposit ? "Setoran" : "Penarikan",
                        style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }
}