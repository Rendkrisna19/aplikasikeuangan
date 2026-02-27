import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  // --- STATE ---
  bool _isDeposit = true; // true = Setor (Hijau), false = Tarik (Orange)
  String _inputAmount = '0';
  Map<String, dynamic>? _selectedStudent;
  bool _isLoading = false;

  // --- FORMATTER ---
  String formatRupiah(String amount) {
    if (amount.isEmpty) return 'Rp 0';
    final number = int.tryParse(amount) ?? 0;
    final format = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(number);
  }

  // --- LOGIKA KEYPAD ---
  void _onKeyTap(String value) {
    setState(() {
      if (value == 'C') {
        _inputAmount = '0';
      } else if (value == 'BACK') {
        if (_inputAmount.length > 1) {
          _inputAmount = _inputAmount.substring(0, _inputAmount.length - 1);
        } else {
          _inputAmount = '0';
        }
      } else {
        if (_inputAmount == '0') {
          _inputAmount = value;
        } else if (_inputAmount.length < 12) {
          _inputAmount += value;
        }
      }
    });
  }

  // --- MODAL PILIH SISWA ---
  void _showStudentPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StudentSearchModal(
        onSelect: (studentData) {
          setState(() {
            _selectedStudent = studentData;
          });
        },
      ),
    );
  }

  // --- EKSEKUSI TRANSAKSI ---
  Future<void> _submitTransaction() async {
    int amount = int.parse(_inputAmount);

    if (_selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pilih siswa dulu!")));
      return;
    }
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Nominal harus lebih dari 0")));
      return;
    }

    int currentBalance = _selectedStudent!['current_balance'] ?? 0;
    if (!_isDeposit && amount > currentBalance) {
      _showErrorDialog("Saldo Tidak Cukup", "Sisa saldo siswa: ${formatRupiah(currentBalance.toString())}");
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(_selectedStudent!['id']);
        DocumentSnapshot userSnapshot = await transaction.get(userRef);

        if (!userSnapshot.exists) throw "User tidak ditemukan!";

        int latestBalance = userSnapshot['current_balance'] ?? 0;
        int newBalance = _isDeposit ? (latestBalance + amount) : (latestBalance - amount);

        if (!_isDeposit && newBalance < 0) throw "Saldo tidak cukup!";

        transaction.update(userRef, {'current_balance': newBalance});

        DocumentReference transRef = FirebaseFirestore.instance.collection('transactions').doc();
        transaction.set(transRef, {
          'student_id': _selectedStudent!['id'],
          'student_name': _selectedStudent!['nama'],
          'student_nis': _selectedStudent!['nis'],
          'type': _isDeposit ? 'deposit' : 'withdrawal',
          'amount': amount,
          'balance_before': latestBalance,
          'balance_after': newBalance,
          'timestamp': FieldValue.serverTimestamp(),
          'petugas': 'Admin',
        });
      });

      setState(() {
        _inputAmount = '0';
        _selectedStudent = null;
        _isLoading = false;
        _isDeposit = true;
      });

      _showSuccessDialog(amount);

    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog("Transaksi Gagal", e.toString());
    }
  }

  // --- DIALOG HELPER ---
  void _showSuccessDialog(int amount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, color: Colors.green, size: 50),
            ),
            const SizedBox(height: 16),
            Text("Transaksi Berhasil!", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              "${_isDeposit ? 'Setoran' : 'Penarikan'} sebesar\n${formatRupiah(amount.toString())}",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.grey[700]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                onPressed: () => Navigator.pop(context),
                child: const Text("Tutup", style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red)),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color activeColor = _isDeposit ? AppColors.primaryGreen : AppColors.accentOrange;

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      // FIX 1: Gunakan SingleChildScrollView agar tidak overflow (Garis Kuning Hitam Hilang)
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(
            children: [
              // --- HEADER ---
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text("Transaksi Tabungan", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              ),

              // --- TOGGLE SWITCH ---
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(30)),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isDeposit = true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _isDeposit ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: _isDeposit ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : [],
                          ),
                          child: Center(child: Text("Setor Tunai", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: _isDeposit ? AppColors.primaryGreen : Colors.grey))),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isDeposit = false),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !_isDeposit ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: !_isDeposit ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : [],
                          ),
                          child: Center(child: Text("Tarik Tunai", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: !_isDeposit ? AppColors.accentOrange : Colors.grey))),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // --- PILIH SISWA ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: InkWell(
                  onTap: _showStudentPicker,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: activeColor.withOpacity(0.1), shape: BoxShape.circle),
                          child: Icon(Icons.person, color: activeColor),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_selectedStudent == null ? "Pilih Siswa" : _selectedStudent!['nama'], style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                              if (_selectedStudent != null)
                                Text("Saldo: ${formatRupiah(_selectedStudent!['current_balance'].toString())}", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // --- DISPLAY NOMINAL ---
              Text("Nominal ${_isDeposit ? 'Masuk' : 'Keluar'}", style: GoogleFonts.poppins(color: Colors.grey)),
              const SizedBox(height: 8),
              Text(formatRupiah(_inputAmount), style: GoogleFonts.poppins(fontSize: 40, fontWeight: FontWeight.bold, color: activeColor)),

              const SizedBox(height: 30),

              // --- NUMERIC KEYPAD (Custom) ---
              Container(
                padding: const EdgeInsets.only(top: 20, bottom: 20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
                ),
                child: Column(
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    _buildKeypadRow(['4', '5', '6']),
                    _buildKeypadRow(['7', '8', '9']),
                    _buildKeypadRow(['C', '0', 'BACK']),
                    
                    // TOMBOL SUBMIT
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          onPressed: _isLoading ? null : _submitTransaction,
                          child: _isLoading 
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text("KONFIRMASI ${_isDeposit ? 'SETORAN' : 'PENARIKAN'}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                        ),
                      ),
                    ),
                    
                    // FIX 2: Tambahkan Spacer kosong di bawah agar tidak ketutup Navigasi
                    const SizedBox(height: 100), 
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4), // Jarak vertikal dikurangi biar muat
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: keys.map((key) {
          return InkWell(
            onTap: () => _onKeyTap(key),
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 80,
              height: 60, // TINGGI DIKURANGI DARI 80 JADI 60 BIAR LEBIH COMPACT
              alignment: Alignment.center,
              child: key == 'BACK'
                  ? const Icon(Icons.backspace_outlined, size: 24)
                  : Text(key, style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w600, color: key == 'C' ? Colors.red : Colors.black)),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// (Biarkan Class _StudentSearchModal tetap sama seperti sebelumnya, tidak ada perubahan)
class _StudentSearchModal extends StatefulWidget {
  final Function(Map<String, dynamic>) onSelect;
  const _StudentSearchModal({required this.onSelect});
  @override
  State<_StudentSearchModal> createState() => _StudentSearchModalState();
}

class _StudentSearchModalState extends State<_StudentSearchModal> {
  String _query = "";
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Text("Pilih Siswa", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => _query = v.toLowerCase()),
            decoration: InputDecoration(
              hintText: "Cari nama atau NIS...",
              prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'siswa').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                var docs = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  return data['nama'].toString().toLowerCase().contains(_query) ||
                         data['nis'].toString().contains(_query);
                }).toList();
                if (docs.isEmpty) return const Center(child: Text("Siswa tidak ditemukan"));
                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    data['id'] = docs[index].id;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                        child: Text(data['nama'][0].toUpperCase(), style: const TextStyle(color: AppColors.primaryGreen)),
                      ),
                      title: Text(data['nama'], style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      subtitle: Text("NIS: ${data['nis']} | Kelas ${data['kelas']}"),
                      onTap: () {
                        widget.onSelect(data);
                        Navigator.pop(context);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}