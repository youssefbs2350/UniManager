import 'package:flutter/material.dart';
import '../api.dart';
import '../ui.dart';
import 'appel_page.dart';

class AujourdhuiPage extends StatefulWidget {
  const AujourdhuiPage({super.key});
  @override
  State<AujourdhuiPage> createState() => _AujourdhuiState();
}

class _AujourdhuiState extends State<AujourdhuiPage> {
  bool showWeek = false;
  late Future<List> future = _fetch();

  Future<List> _fetch() =>
      api('GET', showWeek ? '/emploi' : '/emploi/aujourdhui').then((v) => v as List);

  void _reload() => setState(() {
        future = _fetch();
      });

  String _jourLabel() {
    const jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    return '${jours[now.weekday - 1]} $day/$month/${now.year}';
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        header(showWeek ? 'Emploi du temps' : 'Aujourd’hui', showWeek ? 'Toutes mes séances' : _jourLabel()),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(children: [
            ChoiceChip(
              label: const Text('Aujourd’hui'),
              selected: !showWeek,
              selectedColor: yellow,
              onSelected: (_) {
                if (showWeek) {
                  showWeek = false;
                  _reload();
                }
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Toute la semaine'),
              selected: showWeek,
              selectedColor: yellow,
              onSelected: (_) {
                if (!showWeek) {
                  showWeek = true;
                  _reload();
                }
              },
            ),
          ]),
        ),
        Expanded(
          child: load<List>(
            future,
            (seances) => ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                for (final s in seances)
                  tile(
                    leading: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: yellow, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        showWeek ? '${s['jour']}'.substring(0, 3) : '${s['heure']}'.split(' ').first,
                        style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                    title: '${s['matiere']}',
                    sub: '${showWeek ? '${s['jour']} • ' : ''}${s['heure']} • ${s['classe']} • ${s['salle']}',
                    trailing: FilledButton.tonal(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AppelPage(Map<String, dynamic>.from(s as Map))),
                      ),
                      child: const Text('Appel'),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AppelPage(Map<String, dynamic>.from(s as Map))),
                    ),
                  ),
              ],
            ),
            onRetry: _reload,
          ),
        ),
      ]);
}
