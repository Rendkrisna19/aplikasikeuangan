import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart'; // Wajib untuk Secondary App
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';

class StudentDataPage extends StatefulWidget {
  const StudentDataPage({super.key});

  @override
  State<StudentDataPage> createState() => _StudentDataPageState();
}

class _StudentDataPageState extends State<StudentDataPage> {
  // Controller Form
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _nisController = TextEditingController();
  final TextEditingController _kelasController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _telpController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  String _searchText = "";
  bool _isObscure = true; // Untuk sembunyikan password

  // Format Rupiah
  String formatRupiah(num amount) {
    final formatCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatCurrency.format(amount);
  }

  // --- FUNGSI CREATE ACCOUNT (DIPERBAIKI) ---
  // Mengembalikan String UID agar bisa dipakai untuk ID Database
  Future<String?> _createStudentAccount(String email, String password) async {
    FirebaseApp secondaryApp = await Firebase.initializeApp(
      name: 'SecondaryApp',
      options: Firebase.app().options,
    );

    String? newUid;

    try {
      UserCredential userCredential = await FirebaseAuth.instanceFor(app: secondaryApp).createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      newUid = userCredential.user?.uid; // Ambil UID user baru
    } catch (e) {
      // Biarkan error dilempar agar bisa ditangkap di UI
      rethrow;
    } finally {
      await secondaryApp.delete(); // Hapus app bayangan
    }
    
    return newUid;
  }

  // --- MODAL FORM ---
  void _showStudentForm({DocumentSnapshot? student}) {
    bool isEdit = student != null;

    if (isEdit) {
      _namaController.text = student['nama'];
      _nisController.text = student['nis'];
      _kelasController.text = student['kelas'];
      _telpController.text = student['no_telp'] ?? '-';
      // Email & Password tidak diedit di sini demi keamanan
    } else {
      _namaController.clear();
      _nisController.clear();
      _kelasController.clear();
      _emailController.clear();
      _passwordController.clear();
      _telpController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Modal
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isEdit ? "Edit Data Siswa" : "Tambah Siswa Baru", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context))
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),

              // Form Data Diri
              Text("Data Pribadi", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppColors.primaryGreen)),
              const SizedBox(height: 10),
              _buildInput("Nama Lengkap", _namaController, Icons.person_outline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildInput("NIS", _nisController, Icons.badge_outlined)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildInput("Kelas", _kelasController, Icons.class_outlined)),
                ],
              ),
              const SizedBox(height: 12),
              _buildInput("No. HP / WA", _telpController, Icons.phone_android),

              const SizedBox(height: 20),

              // Form Akun Login (Hanya muncul saat Tambah Baru)
              if (!isEdit) ...[
                Text("Akun Login Siswa", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppColors.accentOrange)),
                const SizedBox(height: 10),
                _buildInput("Email Siswa", _emailController, Icons.email_outlined, type: TextInputType.emailAddress),
                const SizedBox(height: 12),
                
                // Input Password dengan mata (Show/Hide)
                StatefulBuilder(
                  builder: (context, setStatePass) {
                    return TextFormField(
                      controller: _passwordController,
                      obscureText: _isObscure,
                      decoration: InputDecoration(
                        labelText: "Password",
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(_isObscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setStatePass(() => _isObscure = !_isObscure),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  }
                ),
                const SizedBox(height: 8),
                Text("*Email & Password ini digunakan siswa untuk login.", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              ],

              const SizedBox(height: 30),

              // Tombol Simpan
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (_namaController.text.isNotEmpty && _nisController.text.isNotEmpty) {
                      // Validasi Tambahan untuk Tambah Baru
                      if (!isEdit && (_emailController.text.isEmpty || _passwordController.text.isEmpty)) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Email dan Password wajib diisi!")));
                        return;
                      }

                      // Tampilkan Loading
                      showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));

                      try {
                        if (isEdit) {
                          // --- UPDATE DATA ---
                          await FirebaseFirestore.instance.collection('users').doc(student.id).update({
                            'nama': _namaController.text,
                            'nis': _nisController.text,
                            'kelas': _kelasController.text,
                            'no_telp': _telpController.text,
                          });
                        } else {
                          // --- TAMBAH BARU (AUTH + DATABASE) ---
                          
                          // 1. Buat Akun Login di Auth & AMBIL UID-NYA
                          String? newUid = await _createStudentAccount(
                            _emailController.text.trim(), 
                            _passwordController.text.trim()
                          );

                          if (newUid != null) {
                            // 2. Simpan Data ke Firestore MENGGUNAKAN UID TERSEBUT
                            // Agar ID Database sama dengan ID Login
                            await FirebaseFirestore.instance.collection('users').doc(newUid).set({
                              'role': 'siswa',
                              'nama': _namaController.text,
                              'nis': _nisController.text,
                              'kelas': _kelasController.text,
                              'email': _emailController.text.trim(),
                              'no_telp': _telpController.text,
                              'current_balance': 0, // Saldo Awal 0
                              'created_at': FieldValue.serverTimestamp(),
                            });
                          }
                        }

                        Navigator.pop(context); // Tutup Loading
                        Navigator.pop(context); // Tutup Modal
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          backgroundColor: AppColors.primaryGreen, 
                          content: Text(isEdit ? "Data Diupdate!" : "Akun Siswa Berhasil Dibuat!")
                        ));

                      } catch (e) {
                        Navigator.pop(context); // Tutup Loading
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text("Gagal: $e")));
                      }
                    }
                  },
                  child: Text("SIMPAN DATA", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // --- FUNGSI HAPUS ---
  void _deleteStudent(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Siswa?"),
        content: const Text("Data database akan dihapus. (Akun login Auth harus dihapus manual di Firebase Console jika perlu)."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('users').doc(id).delete();
              Navigator.pop(ctx);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text("Data Siswa", style: GoogleFonts.poppins(color: AppColors.textBlack, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white, elevation: 0, centerTitle: true, automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchText = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Cari nama siswa...",
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              ),
            ),
          ),
          // List Siswa
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'siswa').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("Belum ada data siswa", style: GoogleFonts.poppins(color: Colors.grey)));
                }

                var documents = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  return data['nama'].toString().toLowerCase().contains(_searchText);
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: documents.length,
                  itemBuilder: (context, index) {
                    var data = documents[index].data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                          child: Text(data['nama'][0].toUpperCase(), style: const TextStyle(color: AppColors.primaryGreen)),
                        ),
                        title: Text(data['nama'], style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        subtitle: Text("${data['nis']} | Kelas ${data['kelas']}\n${data['email'] ?? ''}", style: GoogleFonts.poppins(fontSize: 12)),
                        trailing: Text(formatRupiah(data['current_balance'] ?? 0), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                        onLongPress: () {
                           _deleteStudent(documents[index].id);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showStudentForm(),
        backgroundColor: AppColors.primaryGreen,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text("Tambah Siswa", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller, IconData icon, {TextInputType type = TextInputType.text}) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}