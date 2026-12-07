import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'krs_data.dart';
import 'krs_page.dart';
import 'profile_page.dart';

class StudentDashboardPage extends StatefulWidget {
  const StudentDashboardPage({super.key});

  @override
  State<StudentDashboardPage> createState() => _StudentDashboardPageState();
}

class _StudentDashboardPageState extends State<StudentDashboardPage> {
  int currentIndex = 0;

  Map<String, dynamic>? userData;
  bool isLoading = true;
  String? errorMessage;
  late Future<List<KrsCourse>> _krs;

  @override
  void initState() {
    super.initState();
    loadUserData();
    _krs = KrsData.load()..ignore();
  }

  Future<void> _refreshKrs() async {
    final request = KrsData.load();
    setState(() {
      _krs = request;
    });
    try {
      await request;
    } catch (_) {
      // The summary's FutureBuilder renders the error.
    }
  }

  Future<void> _openKrs() async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const KrsPage()));
    if (!mounted) return;
    await _refreshKrs();
  }

  Future<void> _refreshHome() async {
    await Future.wait([loadUserData(), _refreshKrs()]);
  }

  Future<void> loadUserData() async {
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

      // Gunakan select() agar mengambil semua kolom yang ada di tabel.
      // Ini mencegah error jika kolom prodi/semester belum dibuat.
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
      debugPrint('Gagal mengambil data user: $e');
      if (!mounted) return;
      if (userData == null) {
        setState(() {
          isLoading = false;
          errorMessage = 'Gagal mengambil data mahasiswa.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF006B4F)),
        ),
      );
    }

    if (errorMessage != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        isLoading = true;
                        errorMessage = null;
                      });
                      loadUserData();
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final String nama = userData?['nama']?.toString() ?? '-';
    final String nim = userData?['nim']?.toString() ?? '-';
    final String prodi = userData?['prodi']?.toString() ?? '-';
    final String semester = userData?['semester']?.toString() ?? '-';

    final pages = <Widget>[
      _StudentHome(
        nama: nama,
        nim: nim,
        prodi: prodi,
        semester: semester,
        onRefresh: _refreshHome,
        krs: _krs,
        onKrsTap: _openKrs,
      ),
      const _PlaceholderPage(
        icon: Icons.calendar_month_outlined,
        title: 'Jadwal Kuliah',
      ),
      const _PlaceholderPage(icon: Icons.qr_code_scanner, title: 'Scan Absen'),
      const ProfilePage(), // Kembali mandiri
    ];

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: currentIndex,
        indicatorColor: const Color(0xFFDCEFE9),
        onDestinationSelected: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Color(0xFF006B4F)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: Color(0xFF006B4F)),
            label: 'Jadwal',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner),
            selectedIcon: Icon(Icons.qr_code_scanner, color: Color(0xFF006B4F)),
            label: 'Scan Absen',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF006B4F)),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HOME DASHBOARD MAHASISWA
// ============================================================

class _StudentHome extends StatelessWidget {
  final String nama;
  final String nim;
  final String prodi;
  final String semester;
  final Future<void> Function() onRefresh;
  final Future<List<KrsCourse>> krs;
  final VoidCallback onKrsTap;

  const _StudentHome({
    required this.nama,
    required this.nim,
    required this.prodi,
    required this.semester,
    required this.onRefresh,
    required this.krs,
    required this.onKrsTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: const Color(0xFF006B4F),
        backgroundColor: Colors.white,
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1EEE9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Color(0xFF006B4F),
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Selamat Datang,',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7A7A7A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF006B4F),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.school_outlined, color: Colors.white70),
                        Spacer(),
                        Text(
                          'MAHASISWA',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      nama,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nim,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _StudentInfo(
                            label: 'Program Studi',
                            value: prodi,
                          ),
                        ),
                        Expanded(
                          child: _StudentInfo(
                            label: 'Semester',
                            value: semester,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Akademik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _AcademicMenu(
                    icon: Icons.menu_book_outlined,
                    title: 'KRS',
                    onTap: onKrsTap,
                  ),
                  const _AcademicMenu(
                    icon: Icons.bar_chart_rounded,
                    title: 'Nilai',
                  ),
                  const _AcademicMenu(
                    icon: Icons.calendar_today_outlined,
                    title: 'Jadwal',
                  ),
                  const _AcademicMenu(
                    icon: Icons.history_edu_outlined,
                    title: 'Presensi',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  onTap: onKrsTap,
                  leading: const Icon(
                    Icons.menu_book_outlined,
                    color: Color(0xFF006B4F),
                  ),
                  title: const Text('KRS Aktif'),
                  subtitle: FutureBuilder<List<KrsCourse>>(
                    future: krs,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Text('Memuat ringkasan…');
                      }
                      if (snapshot.hasError) {
                        return const Text('Ringkasan KRS gagal dimuat');
                      }
                      final courses = snapshot.requireData;
                      return Text(
                        '${courses.length} mata kuliah  •  ${totalKrsCredits(courses)} SKS',
                      );
                    },
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Jadwal Hari Ini',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(color: Color(0xFF006B4F)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const _ScheduleCard(
                time: '08:00 - 09:40',
                course: 'Mobile Programming',
                lecturer: 'Dr. Dedy Kurniadi',
                room: 'Lab Komputer 1',
              ),
              const SizedBox(height: 12),
              const _ScheduleCard(
                time: '10:00 - 11:40',
                course: 'Kecerdasan Buatan',
                lecturer: 'Dosen Pengampu',
                room: 'Ruang 301',
              ),
              const SizedBox(height: 12),
              const _ScheduleCard(
                time: '13:00 - 14:40',
                course: 'Basis Data Lanjut',
                lecturer: 'Dosen Pengampu',
                room: 'Lab Komputer 2',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentInfo extends StatelessWidget {
  final String label;
  final String value;

  const _StudentInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AcademicMenu extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const _AcademicMenu({required this.icon, required this.title, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tile = Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(icon, color: const Color(0xFF006B4F), size: 27),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
    if (onTap == null) return tile;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: tile,
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final String time;
  final String course;
  final String lecturer;
  final String room;

  const _ScheduleCard({
    required this.time,
    required this.course,
    required this.lecturer,
    required this.room,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF006B4F),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: const TextStyle(
                    color: Color(0xFF006B4F),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  course,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  lecturer,
                  style: const TextStyle(
                    color: Color(0xFF777777),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: Color(0xFF777777),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        room,
                        style: const TextStyle(
                          color: Color(0xFF777777),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final IconData icon;
  final String title;

  const _PlaceholderPage({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 60, color: const Color(0xFF006B4F)),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
