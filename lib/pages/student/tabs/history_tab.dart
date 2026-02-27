import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../theme/app_theme.dart';

class HistoryTab extends StatelessWidget {
  final String uid;
  const HistoryTab({super.key, required this.uid});

  String formatRupiah(num amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  String formatDate(Timestamp timestamp) {
    return DateFormat('dd MMM yyyy, HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Riwayat Transaksi", style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white, elevation: 0, centerTitle: true, automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .where('student_id', isEqualTo: uid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Error: Cek Index Firebase!"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Belum ada data"));

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: snapshot.data!.docs.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) {
              var tx = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              bool isDeposit = tx['type'] == 'deposit';
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: isDeposit ? AppColors.lightGreen : AppColors.lightOrange, borderRadius: BorderRadius.circular(8)),
                  child: Icon(isDeposit ? Icons.arrow_downward : Icons.arrow_upward, color: isDeposit ? AppColors.primaryGreen : AppColors.accentOrange),
                ),
                title: Text(isDeposit ? "Setoran" : "Penarikan", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                subtitle: Text(formatDate(tx['timestamp']), style: GoogleFonts.poppins(fontSize: 12)),
                trailing: Text(formatRupiah(tx['amount']), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: isDeposit ? AppColors.primaryGreen : AppColors.accentOrange)),
              );
            },
          );
        },
      ),
    );
  }
}