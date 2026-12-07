import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'krs_data.dart';

const _green = Color(0xFF006B4F);

class KrsPage extends StatefulWidget {
  const KrsPage({super.key});

  @override
  State<KrsPage> createState() => _KrsPageState();
}

class _KrsPageState extends State<KrsPage> {
  late Future<List<KrsCourse>> _krs;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _krs = KrsData.load();
  }

  void _refresh() {
    final request = KrsData.load();
    request.ignore();
    setState(() {
      _krs = request;
    });
  }

  Future<void> _add() async {
    if (_busy) return;
    final form = GlobalKey<FormState>();
    String code = '';
    String name = '';
    String credits = '';

    final course = await showDialog<KrsCourse>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah mata kuliah'),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Kode mata kuliah',
                ),
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                onChanged: (value) => code = value.trim(),
                validator: (_) =>
                    code.isEmpty ? 'Masukkan kode mata kuliah.' : null,
              ),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Nama mata kuliah',
                ),
                textInputAction: TextInputAction.next,
                onChanged: (value) => name = value.trim(),
                validator: (_) =>
                    name.isEmpty ? 'Masukkan nama mata kuliah.' : null,
              ),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Jumlah SKS'),
                keyboardType: TextInputType.number,
                onChanged: (value) => credits = value.trim(),
                validator: (_) {
                  final value = int.tryParse(credits);
                  if (value == null || value <= 0 || value > 2147483647) {
                    return 'Masukkan jumlah SKS yang valid.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(context, (
                code: code.toUpperCase(),
                name: name,
                credits: int.parse(credits),
              ));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (course == null || !mounted) return;
    await _change(
      () => KrsData.add(course),
      'Mata kuliah ditambahkan.',
      'menambahkan',
    );
  }

  Future<void> _remove(KrsCourse course) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus mata kuliah?'),
        content: Text('${course.name} akan dihapus dari KRS aktif Anda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _change(
      () => KrsData.remove(course.code),
      'Mata kuliah dihapus.',
      'menghapus',
    );
  }

  Future<void> _change(
    Future<void> Function() write,
    String success,
    String action,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    var message = success;
    try {
      await write();
    } on PostgrestException catch (error) {
      message = switch (error.code) {
        '23505' => 'Kode mata kuliah ini sudah ada di KRS.',
        '42501' =>
          'Akses ditolak. Periksa kebijakan tambah dan hapus KRS di Supabase.',
        _ => 'Gagal $action mata kuliah. Coba lagi.',
      };
    } catch (_) {
      message = 'Gagal $action mata kuliah. Coba lagi.';
    }
    if (!mounted) return;
    final request = KrsData.load();
    request.ignore();
    setState(() {
      _busy = false;
      _krs = request;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          title: const Text('Kartu Rencana Studi'),
          actions: [
            IconButton(
              onPressed: _busy ? null : _refresh,
              tooltip: 'Muat ulang KRS',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: FutureBuilder<List<KrsCourse>>(
            future: _krs,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('KRS gagal dimuat.'),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final courses = snapshot.requireData;
              return Column(
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.menu_book_outlined,
                                color: Colors.white,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'KRS Aktif',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${courses.length} mata kuliah  •  ${totalKrsCredits(courses)} SKS',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _busy ? null : _add,
                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah mata kuliah'),
                        ),
                        const SizedBox(height: 20),
                        if (courses.isEmpty)
                          const Card(
                            child: ListTile(
                              leading: Icon(Icons.menu_book_outlined),
                              title: Text('Belum ada mata kuliah'),
                              subtitle: Text(
                                'Tambahkan mata kuliah untuk mengisi KRS Anda.',
                              ),
                            ),
                          ),
                        for (final course in courses)
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE1EEE9),
                                foregroundColor: _green,
                                child: Icon(Icons.school_outlined),
                              ),
                              title: Text(course.name),
                              subtitle: Text(
                                '${course.code}  •  ${course.credits} SKS',
                              ),
                              trailing: IconButton(
                                tooltip: 'Hapus ${course.name}',
                                onPressed: _busy ? null : () => _remove(course),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
