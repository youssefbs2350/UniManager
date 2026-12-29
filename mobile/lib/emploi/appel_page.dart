import 'package:flutter/material.dart';
import '../api.dart';
import '../ui.dart';

class AppelPage extends StatefulWidget {
  final Map<String, dynamic> seance;
  const AppelPage(this.seance, {super.key});
  @override
  State<AppelPage> createState() => _AppelState();
}

class _AppelState extends State<AppelPage> {
  late Future<List> future = _fetch();
  final Set<String> absents = {};
  bool justifiee = false;
  bool saving = false;
  String date = DateTime.now().toIso8601String().substring(0, 10);

  String get classe => '${widget.seance['classe']}';
  String get matiere => '${widget.seance['matiere']}';

  Future<List> _fetch() =>
      api('GET', '/etudiants?classe=${Uri.encodeQueryComponent(classe)}').then((v) => v as List);

  void _reload() => setState(() {
        future = _fetch();
      });

  Future<void> _submit() async {
    if (absents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun absent coché : toute la classe est présente.')),
      );
      Navigator.pop(context);
      return;
    }
    setState(() => saving = true);
    try {
      final res = await api('POST', '/emploi/appel', {
        'seanceId': widget.seance['id'],
        'date': date,
        'absents': absents.toList(),
        'justifiee': justifiee,
      }) as Map;
      if (!mounted) return;
      final saved = res['enregistrees'] ?? 0;
      final skipped = res['dejaExistantes'] ?? 0;
      final msg = skipped > 0
          ? '$saved absence(s) enregistrée(s), $skipped déjà existante(s).'
          : '$saved absence(s) enregistrée(s).';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showDialog(context: context, builder: (_) => AlertDialog(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showDialog(context: context, builder: (_) => AlertDialog(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Appel de séance')),
        body: Column(children: [
          header(matiere, '$classe • ${widget.seance['heure']} • ${widget.seance['salle']}'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                TextButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(date) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d != null && mounted) setState(() => date = d.toIso8601String().substring(0, 10));
                  },
                  icon: const Icon(Icons.calendar_month, color: ink),
                  label: Text(date, style: const TextStyle(color: ink, fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                const Text('Justifiée', style: TextStyle(fontSize: 13)),
                Switch(value: justifiee, onChanged: (v) => setState(() => justifiee = v)),
              ]),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Cochez les étudiants absents :', style: TextStyle(fontWeight: FontWeight.w700, color: ink)),
            ),
          ),
          Expanded(
            child: load<List>(
              future,
              (etudiants) => ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final e in etudiants)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Material(
                        color: absents.contains('${e['id']}') ? red.withValues(alpha: 0.08) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        child: CheckboxListTile(
                          value: absents.contains('${e['id']}'),
                          activeColor: red,
                          secondary: CircleAvatar(
                            backgroundColor: absents.contains('${e['id']}') ? red : ink,
                            foregroundColor: Colors.white,
                            child: Text('${e['nom']}'[0]),
                          ),
                          title: Text('${e['nom']}', style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                          subtitle: Text(absents.contains('${e['id']}') ? 'Absent' : 'Présent'),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              absents.add('${e['id']}');
                            } else {
                              absents.remove('${e['id']}');
                            }
                          }),
                        ),
                      ),
                    ),
                ],
              ),
              onRetry: _reload,
            ),
          ),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: saving ? null : _submit,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                absents.isEmpty ? 'Tout le monde présent' : 'Enregistrer l’appel (${absents.length} absent${absents.length > 1 ? 's' : ''})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      );
}
