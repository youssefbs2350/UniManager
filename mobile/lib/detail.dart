import 'package:flutter/material.dart';
import 'api.dart';
import 'form.dart';
import 'ui.dart';

class DetailPage extends StatefulWidget {
  final String id, nom, classe;
  const DetailPage(this.id, this.nom, this.classe, {super.key});
  @override
  State<DetailPage> createState() => _DetailState();
}

class _DetailState extends State<DetailPage> {
  late Future<List<List>> data = fetch();
  int tab = 0;
  String? filterMatiere;

  Future<List<List>> fetch() async => [
        await api('GET', '/notes?etudiantId=${widget.id}') as List,
        await api('GET', '/absences?etudiantId=${widget.id}') as List,
      ];

  void reload() => setState(() {
        data = fetch();
      });

  String get path => tab == 0 ? '/notes' : '/absences';

  Future<void> edit([Map? item]) async {
    final ok = await showModalBottomSheet<bool>(
        context: context, isScrollControlled: true, builder: (_) => EditForm(widget.id, widget.classe, path, item));
    if (ok == true && mounted) reload();
  }

  Future<void> remove(String id) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: const Text('Supprimer cet élément ?'), actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
            ]));
    if (ok != true) return;
    try {
      await api('DELETE', '$path/$id');
      if (mounted) reload();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void analyse() => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        final f = api('GET', '/ia/analyse/${widget.id}').then((v) => v as Map);
        return SafeArea(
            child: SizedBox(
                height: 360,
                child: load<Map>(f, (r) => ListView(padding: const EdgeInsets.all(24), children: [
                      const Text('Analyse pédagogique', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
                      const SizedBox(height: 12),
                      Text(r['texte'], style: const TextStyle(fontSize: 16, height: 1.5)),
                      const SizedBox(height: 12),
                      Text('Source : ${r['source']}. À vérifier par l’enseignant.', style: const TextStyle(color: Colors.grey)),
                    ]))));
      });

  double _computeAvg(List notes) {
    double s = 0, c = 0;
    for (final n in notes) {
      s += (n['valeur'] as num) * (n['coefficient'] as num);
      c += (n['coefficient'] as num);
    }
    return c == 0 ? -1 : s / c;
  }

  Map<String, double> _avgByMatiere(List notes) {
    final grouped = <String, List>{};
    for (final n in notes) {
      grouped.putIfAbsent('${n['matiere']}', () => []).add(n);
    }
    final result = <String, double>{};
    final keys = grouped.keys.toList()..sort();
    for (final k in keys) {
      result[k] = _computeAvg(grouped[k]!);
    }
    return result;
  }

  Widget average(List notes, String label) {
    final m = _computeAvg(notes);
    final hasNotes = m >= 0;
    final avgValue = hasNotes ? m : 0.0;
    final color = hasNotes ? (avgValue >= 10 ? green : red) : ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: avgValue),
          duration: const Duration(milliseconds: 600),
          builder: (_, v, __) => SizedBox(
            width: 130,
            height: 130,
            child: Stack(fit: StackFit.expand, alignment: Alignment.center, children: [
              CircularProgressIndicator(value: hasNotes ? v / 20 : 0, strokeWidth: 11, backgroundColor: Colors.white, color: color),
              Center(
                child: Text(
                  hasNotes ? v.toStringAsFixed(2) : '—',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: color),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
      ]),
    );
  }

  Widget matiereFilterAndAverages(List allNotes) {
    final avgs = _avgByMatiere(allNotes);
    if (avgs.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Toutes'),
              selected: filterMatiere == null,
              selectedColor: yellow,
              onSelected: (_) => setState(() => filterMatiere = null),
            ),
          ),
          for (final entry in avgs.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${entry.key} : ${entry.value.toStringAsFixed(2)}'),
                selected: filterMatiere == entry.key,
                selectedColor: yellow,
                avatar: CircleAvatar(
                  radius: 6,
                  backgroundColor: entry.value >= 10 ? green : red,
                ),
                onSelected: (_) => setState(() => filterMatiere = filterMatiere == entry.key ? null : entry.key),
              ),
            ),
        ]),
      ),
    ]);
  }

  Widget row(Map x) {
    final note = tab == 0;
    final just = x['justifiee'] == true;
    String sub;
    if (note) {
      final parts = <String>[
        if (x['type'] != null && '${x['type']}'.isNotEmpty) '${x['type']}',
        if (x['semestre'] != null && '${x['semestre']}'.isNotEmpty) '${x['semestre']}',
        if (x['date'] != null && '${x['date']}'.isNotEmpty) '${x['date']}',
        'Coef ${x['coefficient']}',
      ];
      sub = parts.join(' • ');
    } else {
      sub = '${x['date']}, ${just ? 'justifiée' : 'non justifiée'}';
    }
    final valeur = (x['valeur'] as num?) ?? 0;
    return tile(
      leading: note
          ? CircleAvatar(
              backgroundColor: valeur >= 10 ? green : red,
              foregroundColor: Colors.white,
              child: Text('$valeur', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            )
          : Icon(just ? Icons.check_circle : Icons.cancel, color: just ? green : red, size: 36),
      title: x['matiere'],
      sub: sub,
      trailing: IconButton(tooltip: 'Supprimer', icon: const Icon(Icons.delete_outline), onPressed: () => remove(x['id'])),
      onTap: () => edit(x),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(actions: [
          TextButton.icon(onPressed: analyse, icon: const Icon(Icons.auto_awesome, color: yellow), label: const Text('Analyse IA', style: TextStyle(color: yellow))),
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => edit(), icon: const Icon(Icons.add), label: Text(tab == 0 ? 'Ajouter une note' : 'Ajouter une absence')),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.grade), label: 'Notes'),
              NavigationDestination(icon: Icon(Icons.event_busy), label: 'Absences'),
            ]),
        body: Column(children: [
          header(widget.nom, '${widget.classe} • ${tab == 0 ? 'Notes et moyennes' : 'Suivi des absences'}'),
          Expanded(
            child: load<List<List>>(
              data,
              (d) {
                final allNotes = d[0];
                final visibleNotes = filterMatiere == null
                    ? allNotes
                    : allNotes.where((n) => '${n['matiere']}' == filterMatiere).toList();
                final items = tab == 0 ? visibleNotes : d[1];
                return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
                  if (tab == 0) Center(child: average(visibleNotes, filterMatiere == null ? 'Moyenne générale' : 'Moyenne : $filterMatiere')),
                  if (tab == 0) matiereFilterAndAverages(allNotes),
                  if (items.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Rien pour le moment. Utilisez le bouton Ajouter.'))),
                  for (final x in items) row(x),
                ]);
              },
              onRetry: reload,
            ),
          ),
        ]),
      );
}
