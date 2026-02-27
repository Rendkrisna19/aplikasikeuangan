import 'dart:convert';
import 'dart:typed_data'; // Tambahan untuk Uint8List
// import 'dart:io';  <-- INI PENYEBAB ERROR DI WEB (JANGAN DIPAKAI)
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../theme/app_theme.dart';

class ProfileTab extends StatelessWidget {
  final Map<String, dynamic> userData;
  final String uid;
  final VoidCallback onLogout;

  const ProfileTab({super.key, required this.userData, required this.uid, required this.onLogout});

  // --- FUNGSI UPLOAD FOTO (FIXED SUPPORT WEB & ANDROID) ---
  Future<void> pickAndSaveImage(BuildContext context) async {
    try {
      final ImagePicker picker = ImagePicker();
      
      // Ambil gambar dari galeri
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery, 
        imageQuality: 20 // Kompres biar ringan
      ); 
      
      if (image != null) {
        // Tampilkan loading snackbar
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Memproses foto...")));
        
        // FIX: BACA BYTES LANGSUNG DARI XFILE (JANGAN PAKAI DART:IO FILE)
        Uint8List imageBytes = await image.readAsBytes();
        String base64Image = base64Encode(imageBytes);

        // Simpan ke Firestore
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'photo_base64': base64Image
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.green, content: Text("Foto Profil Berhasil Diganti!"))
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Colors.red, content: Text("Gagal: $e"))
      );
    }
  }

  void showEditModal(BuildContext context) {
    final telpCtrl = TextEditingController(text: userData['no_telp'] ?? '');
    final emailCtrl = TextEditingController(text: userData['email'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Edit Biodata", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: telpCtrl, decoration: InputDecoration(labelText: "No. Telepon", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 16),
            TextField(controller: emailCtrl, decoration: InputDecoration(labelText: "Email", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await FirebaseFirestore.instance.collection('users').doc(uid).update({'no_telp': telpCtrl.text, 'email': emailCtrl.text});
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen, padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 120),
      child: Column(
        children: [
          // Foto Profil
          Stack(
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primaryGreen, width: 3),
                  color: Colors.grey[200],
                  image: (userData['photo_base64'] != null && userData['photo_base64'] != "")
                      ? DecorationImage(image: MemoryImage(base64Decode(userData['photo_base64'])), fit: BoxFit.cover)
                      : null,
                ),
                child: (userData['photo_base64'] == null || userData['photo_base64'] == "") 
                    ? const Icon(Icons.person, size: 60, color: Colors.grey) : null,
              ),
              Positioned(
                bottom: 0, right: 0,
                child: InkWell(
                  onTap: () => pickAndSaveImage(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: AppColors.accentOrange, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                  ),
                ),
              )
            ],
          ),
          
          const SizedBox(height: 16),
          Text(userData['nama'] ?? '-', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
          Text("Siswa Aktif", style: GoogleFonts.poppins(color: AppColors.primaryGreen, fontWeight: FontWeight.w500)),
          const SizedBox(height: 30),
          
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => showEditModal(context),
              icon: const Icon(Icons.edit, size: 16, color: AppColors.accentOrange),
              label: Text("Edit Biodata", style: GoogleFonts.poppins(color: AppColors.accentOrange)),
            ),
          ),

          _buildItem(Icons.badge_outlined, "NIS", userData['nis'] ?? '-'),
          _buildItem(Icons.class_outlined, "Kelas", userData['kelas'] ?? '-'),
          _buildItem(Icons.phone_android, "No. Telepon", userData['no_telp'] ?? '-'),
          _buildItem(Icons.email_outlined, "Email", userData['email'] ?? '-'),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, color: Colors.red),
              label: Text("Keluar Aplikasi", style: GoogleFonts.poppins(color: Colors.red, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
            Text(value, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
          ]))
        ],
      ),
    );
  }
}