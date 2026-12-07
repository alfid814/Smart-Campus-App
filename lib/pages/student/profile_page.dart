import 'package:flutter/material.dart';
import 'package:mobile_programming/pages/login_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// 1. Ubah menjadi StatefulWidget
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // 2. Siapkan variabel state
  Map<String, dynamic>? userData;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchProfileData(); // Panggil fungsi saat halaman dimuat
  }

  // 3. Fungsi untuk mengambil data langsung dari Supabase
  Future<void> fetchProfileData() async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;

      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
          errorMessage = 'User belum login.';
        });
        return;
      }

      // Mengambil semua kolom dari tabel 'users' berdasarkan ID yang login
      final data = await Supabase.instance.client
          .from('users')
          .select()
          .eq('id', currentUser.id)
          .single();

      if (!mounted) return;
      setState(() {
        userData = data;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('Gagal load profile: $e');
      if (!mounted) return;
      setState(() {
        isLoading = false;
        if (userData == null) {
          errorMessage = 'Gagal memuat data profil.';
        }
      });
    }
  }

  Future<void> logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tampilkan loading berputar jika data sedang diambil
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF006B4F)),
        ),
      );
    }

    // Tampilkan pesan error jika gagal mengambil data
    if (errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 50, color: Colors.red),
              const SizedBox(height: 16),
              Text(errorMessage!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    isLoading = true;
                    errorMessage = null;
                  });
                  fetchProfileData();
                },
                child: const Text('Coba Lagi'),
              )
            ],
          ),
        ),
      );
    }

    // 4. Ambil data dari variabel
    final String nama = userData?['nama']?.toString() ?? 'Tanpa Nama';
    final String nim = userData?['nim']?.toString() ?? '-';
    final String prodi = userData?['prodi']?.toString() ?? '-';

    return SafeArea(
      // 5. Tambahkan RefreshIndicator (Tarik ke bawah untuk refresh)
      child: RefreshIndicator(
        color: const Color(0xFF006B4F),
        onRefresh: fetchProfileData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(), // Wajib agar bisa ditarik meski layar penuh
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 30),
              const Center(
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: Color(0xFFDCEFE9),
                  child: Icon(Icons.person, size: 58, color: Color(0xFF006B4F)),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  nama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 5),
              Center(
                child: Text(
                  nim,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF777777)),
                ),
              ),
              const SizedBox(height: 5),
              Center(
                child: Text(
                  prodi,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF777777)),
                ),
              ),
              const SizedBox(height: 35),
              const Text(
                'Informasi Akun',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              _ProfileMenu(
                icon: Icons.person_outline,
                title: 'Data Pribadi',
                onTap: () {},
              ),
              _ProfileMenu(
                icon: Icons.school_outlined,
                title: 'Data Akademik',
                onTap: () {},
              ),
              _ProfileMenu(
                icon: Icons.lock_outline,
                title: 'Ubah Password',
                onTap: () {},
              ),
              _ProfileMenu(
                icon: Icons.settings_outlined,
                title: 'Pengaturan',
                onTap: () {},
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: () => logout(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Keluar',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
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

class _ProfileMenu extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileMenu({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: onTap,
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFDCEFE9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF006B4F)),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          trailing: const Icon(Icons.chevron_right, color: Color(0xFF999999)),
        ),
      ),
    );
  }
}