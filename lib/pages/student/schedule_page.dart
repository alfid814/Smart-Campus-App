import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final SupabaseClient supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  Map<String, dynamic>? periodeAktif;

  List<Map<String, dynamic>> jadwalSeminggu = [];

  @override
  void initState() {
    super.initState();
    loadSchedule();
  }

  // ============================================================
  // FORMAT JAM
  // 08:00:00 -> 08:00
  // ============================================================

  String formatJam(dynamic value) {
    final text = value?.toString() ?? '-';

    if (text.length >= 5) {
      return text.substring(0, 5);
    }

    return text;
  }

  // ============================================================
  // URUTAN HARI
  // ============================================================

  int urutanHari(String hari) {
    switch (hari) {
      case 'Senin':
        return 1;
      case 'Selasa':
        return 2;
      case 'Rabu':
        return 3;
      case 'Kamis':
        return 4;
      case 'Jumat':
        return 5;
      case 'Sabtu':
        return 6;
      case 'Minggu':
        return 7;
      default:
        return 8;
    }
  }

  // ============================================================
  // LOAD JADWAL
  // ============================================================

  Future<void> loadSchedule() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
          errorMessage = 'User belum login.';
        });

        return;
      }

      // ----------------------------------------------------------
      // PERIODE AKTIF
      // ----------------------------------------------------------

      final periode = await supabase
          .from('periode')
          .select('id, tahun_ajaran, semester, aktif')
          .eq('aktif', true)
          .limit(1)
          .maybeSingle();

      if (periode == null) {
        if (!mounted) return;

        setState(() {
          periodeAktif = null;
          jadwalSeminggu = [];
          isLoading = false;
          errorMessage = null;
        });

        return;
      }

      // ----------------------------------------------------------
      // AMBIL KRS USER
      // ----------------------------------------------------------

      final krsResponse = await supabase
          .from('krs')
          .select('mata_kuliah_id')
          .eq('mahasiswa_id', user.id)
          .eq('periode_id', periode['id']);

      final daftarKrs = (krsResponse as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (daftarKrs.isEmpty) {
        if (!mounted) return;

        setState(() {
          periodeAktif = Map<String, dynamic>.from(periode);

          jadwalSeminggu = [];

          isLoading = false;
          errorMessage = null;
        });

        return;
      }

      // ----------------------------------------------------------
      // ID MATA KULIAH YANG ADA DI KRS
      // ----------------------------------------------------------

      final mataKuliahKrs = daftarKrs
          .map((item) => item['mata_kuliah_id'].toString())
          .toSet();

      // ----------------------------------------------------------
      // AMBIL SEMUA JADWAL PERIODE AKTIF
      // ----------------------------------------------------------

      final jadwalResponse = await supabase
          .from('jadwal')
          .select('''
            id,
            mata_kuliah_id,
            periode_id,
            hari,
            jam_mulai,
            jam_selesai,
            ruangan,
            dosen,
            mata_kuliah (
              id,
              kode_mk,
              nama_mk,
              sks,
              semester
            )
          ''')
          .eq('periode_id', periode['id']);

      final semuaJadwal = (jadwalResponse as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      // ----------------------------------------------------------
      // FILTER HANYA MATA KULIAH DALAM KRS
      // ----------------------------------------------------------

      final jadwalKrs = semuaJadwal
          .where(
            (jadwal) =>
                mataKuliahKrs.contains(jadwal['mata_kuliah_id'].toString()),
          )
          .toList();

      // ----------------------------------------------------------
      // URUTKAN:
      // SENIN -> MINGGU
      // LALU JAM PAGI -> SORE
      // ----------------------------------------------------------

      jadwalKrs.sort((a, b) {
        final hariA = urutanHari(a['hari']?.toString() ?? '');

        final hariB = urutanHari(b['hari']?.toString() ?? '');

        if (hariA != hariB) {
          return hariA.compareTo(hariB);
        }

        final jamA = a['jam_mulai']?.toString() ?? '';

        final jamB = b['jam_mulai']?.toString() ?? '';

        return jamA.compareTo(jamB);
      });

      if (!mounted) return;

      setState(() {
        periodeAktif = Map<String, dynamic>.from(periode);

        jadwalSeminggu = jadwalKrs;

        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('ERROR LOAD SCHEDULE: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Gagal mengambil jadwal kuliah.';
      });
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SafeArea(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF006B4F)),
        ),
      );
    }

    if (errorMessage != null) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 60, color: Colors.red),

                const SizedBox(height: 16),

                Text(errorMessage!, textAlign: TextAlign.center),

                const SizedBox(height: 20),

                FilledButton(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                      errorMessage = null;
                    });

                    loadSchedule();
                  },
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: RefreshIndicator(
        color: const Color(0xFF006B4F),
        backgroundColor: Colors.white,
        onRefresh: loadSchedule,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),

          children: [
            // =================================================
            // HEADER
            // =================================================
            const Text(
              'Jadwal Kuliah',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),

            const SizedBox(height: 6),

            const Text(
              'Jadwal berdasarkan mata kuliah pada KRS aktif.',
              style: TextStyle(color: Color(0xFF777777)),
            ),

            const SizedBox(height: 20),

            // =================================================
            // PERIODE
            // =================================================
            _PeriodeCard(periode: periodeAktif),

            const SizedBox(height: 28),

            // =================================================
            // JADWAL
            // =================================================
            if (jadwalSeminggu.isEmpty)
              const _EmptySchedule()
            else
              ..._buildWeeklySchedule(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // GROUP JADWAL PER HARI
  // ============================================================

  List<Widget> _buildWeeklySchedule() {
    const daftarHari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    final widgets = <Widget>[];

    for (final hari in daftarHari) {
      final jadwalHari = jadwalSeminggu
          .where((item) => item['hari']?.toString() == hari)
          .toList();

      if (jadwalHari.isEmpty) {
        continue;
      }

      widgets.add(_DayHeader(hari: hari, jumlah: jadwalHari.length));

      widgets.add(const SizedBox(height: 12));

      for (final item in jadwalHari) {
        final mkRaw = item['mata_kuliah'];

        final mk = mkRaw is Map
            ? Map<String, dynamic>.from(mkRaw)
            : <String, dynamic>{};

        widgets.add(
          _ScheduleCard(
            time:
                '${formatJam(item['jam_mulai'])} - ${formatJam(item['jam_selesai'])}',
            kode: mk['kode_mk']?.toString() ?? '-',
            course: mk['nama_mk']?.toString() ?? '-',
            lecturer: item['dosen']?.toString() ?? '-',
            room: item['ruangan']?.toString() ?? '-',
          ),
        );

        widgets.add(const SizedBox(height: 12));
      }

      widgets.add(const SizedBox(height: 14));
    }

    return widgets;
  }
}

// ============================================================
// PERIODE CARD
// ============================================================

class _PeriodeCard extends StatelessWidget {
  final Map<String, dynamic>? periode;

  const _PeriodeCard({required this.periode});

  @override
  Widget build(BuildContext context) {
    final tahun = periode?['tahun_ajaran']?.toString() ?? '-';

    final semester = periode?['semester']?.toString() ?? '-';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF006B4F),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.calendar_month, color: Colors.white),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Periode Akademik',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),

                const SizedBox(height: 3),

                Text(
                  periode == null
                      ? 'Belum ada periode aktif'
                      : '$tahun • $semester',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HEADER HARI
// ============================================================

class _DayHeader extends StatelessWidget {
  final String hari;
  final int jumlah;

  const _DayHeader({required this.hari, required this.jumlah});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            hari,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFDCEFE9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$jumlah Jadwal',
            style: const TextStyle(
              color: Color(0xFF006B4F),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SCHEDULE CARD
// ============================================================

class _ScheduleCard extends StatelessWidget {
  final String time;
  final String kode;
  final String course;
  final String lecturer;
  final String room;

  const _ScheduleCard({
    required this.time,
    required this.kode,
    required this.course,
    required this.lecturer,
    required this.room,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
            height: 92,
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

                const SizedBox(height: 4),

                Text(
                  kode,
                  style: const TextStyle(
                    color: Color(0xFF006B4F),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 3),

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

// ============================================================
// EMPTY JADWAL
// ============================================================

class _EmptySchedule extends StatelessWidget {
  const _EmptySchedule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 46,
            color: Color(0xFFAAAAAA),
          ),

          SizedBox(height: 12),

          Text(
            'Belum ada jadwal kuliah.',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),

          SizedBox(height: 5),

          Text(
            'Jadwal akan muncul berdasarkan mata kuliah yang diambil pada KRS.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF777777), fontSize: 12),
          ),
        ],
      ),
    );
  }
}