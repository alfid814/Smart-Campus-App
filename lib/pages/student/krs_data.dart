import 'package:supabase_flutter/supabase_flutter.dart';

typedef KrsCourse = ({String code, String name, int credits});

int totalKrsCredits(List<KrsCourse> courses) =>
    courses.fold(0, (total, course) => total + course.credits);

class KrsData {
  static SupabaseClient get _client => Supabase.instance.client;

  static String get _studentId {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sesi mahasiswa tidak tersedia.');
    return user.id;
  }

  static Future<List<KrsCourse>> load() async {
    final rows = await _client
        .from('krs')
        .select('kode_mk, nama_mk, sks')
        .eq('mahasiswa_id', _studentId)
        .order('kode_mk');
    return [
      for (final row in rows)
        (
          code: row['kode_mk'] as String,
          name: row['nama_mk'] as String,
          credits: row['sks'] as int,
        ),
    ];
  }

  static Future<void> add(KrsCourse course) async {
    await _client.from('krs').insert({
      'mahasiswa_id': _studentId,
      'kode_mk': course.code,
      'nama_mk': course.name,
      'sks': course.credits,
    });
  }

  static Future<void> remove(String code) async {
    final deleted = await _client
        .from('krs')
        .delete()
        .eq('mahasiswa_id', _studentId)
        .eq('kode_mk', code)
        .select('kode_mk');
    if (deleted.isEmpty) throw StateError('Baris KRS tidak dapat dihapus.');
  }
}
