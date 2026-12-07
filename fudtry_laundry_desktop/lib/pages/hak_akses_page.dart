import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class HakAksesPage extends StatefulWidget {
  const HakAksesPage({super.key});
  @override
  State<HakAksesPage> createState() => _HakAksesPageState();
}

class _HakAksesPageState extends State<HakAksesPage> {
  late Map<String, Set<String>> draft;

  @override
  void initState() {
    super.initState();
    final hak = context.read<AppState>().hak;
    draft = {for (final e in hak.entries) e.key: {...e.value}};
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return PageFrame(
      title: 'Hak Akses',
      subtitle: 'Atur akses menu dan tindakan untuk setiap jabatan.',
      child: CardBox(
        padding: EdgeInsets.zero,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(children: [
              const Expanded(child: SectionTitle(title: 'Matriks Hak Akses', subtitle: 'Centang menu atau tindakan yang dapat digunakan oleh setiap jabatan.')),
              OutlinedButton(onPressed: () => setState(() => draft = defaultHak()), child: const Text('Reset ke Default')),
            ]),
          ),
          SimpleTable(
            cols: [
              const TCol('Menu / Aksi', 4),
              for (final j in jabatanList) TCol(j, 2, center: true),
            ],
            rows: [
              for (final m in menuAkses)
                [
                  Text(m, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  for (final j in jabatanList)
                    j == 'Admin'
                        ? const Checkbox(value: true, onChanged: null)
                        : Checkbox(
                            value: draft[j]?.contains(m) ?? false,
                            onChanged: (v) => setState(() {
                              final set = draft.putIfAbsent(j, () => <String>{});
                              v == true ? set.add(m) : set.remove(m);
                            }),
                          ),
                ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF475569)),
                onPressed: () {
                  s.simpanHak(draft);
                  toast(context, 'Hak akses disimpan');
                },
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Simpan Perubahan'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
