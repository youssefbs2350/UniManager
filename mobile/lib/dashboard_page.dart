import 'package:flutter/material.dart';
import 'api.dart';
import 'detail.dart';
import 'main.dart';
import 'ui.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardState();
}

class _DashboardState extends State<DashboardPage> {
  late Future<Map> future = api('GET', '/dashboard').then((v) => v as Map);

  void reload() => setState(() {
        future = api('GET', '/dashboard').then((v) => v as Map);
      });

  Widget _kpi(String label, String value, Color accent, IconData icon) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            CircleAvatar(backgroundColor: accent.withValues(alpha: 0.14), child: Icon(icon, color: accent, size: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: accent)),
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );

  Widget _sectionTitle(String text, IconData icon, Color color) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ink)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Column(children: [
        header('Tableau de bord', 'Suivi de vos classes et alertes'),
        Expanded(
          child: load<Map>(
            future,
            (d) {
              final classes = (d['moyennesParClasse'] as List?) ?? [];
              final low = (d['etudiantsEnDifficulte'] as List?) ?? [];
              final abs = (d['etudiantsAbsents'] as List?) ?? [];
              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Row(children: [
                      _kpi('Classes', '${d['totalClasses'] ?? 0}', ink, Icons.school),
                      const SizedBox(width: 10),
                      _kpi('Étudiants', '${d['totalEtudiants'] ?? 0}', green, Icons.groups),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Row(children: [
                      _kpi('Sous 10/20', '${low.length}', red, Icons.trending_down),
                      const SizedBox(width: 10),
                      _kpi('≥ 3 abs. NJ', '${abs.length}', const Color(0xFFC97A00), Icons.event_busy),
                    ]),
                  ),
                  _sectionTitle('Moyenne par classe', Icons.analytics_outlined, ink),
                  if (classes.isEmpty)
                    const Padding(padding: EdgeInsets.all(16), child: Text('Aucune classe attribuée.')),
                  for (final c in classes)
                    tile(
                      leading: CircleAvatar(
                        backgroundColor: c['moyenne'] == null
                            ? ink
                            : ((c['moyenne'] as num) >= 10 ? green : red),
                        foregroundColor: Colors.white,
                        child: Text(
                          c['moyenne'] == null ? '—' : (c['moyenne'] as num).toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: '${c['classe']}',
                      sub: '${c['nbEtudiants']} étudiant(s)',
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EtudiantsPage('${c['classe']}'))),
                    ),
                  _sectionTitle('Étudiants sous 10/20', Icons.warning_amber_rounded, red),
                  if (low.isEmpty)
                    const Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, 8), child: Text('Aucun étudiant sous la moyenne.', style: TextStyle(color: Colors.grey))),
                  for (final e in low)
                    tile(
                      leading: CircleAvatar(
                        backgroundColor: red,
                        foregroundColor: Colors.white,
                        child: Text((e['moyenne'] as num).toStringAsFixed(1), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                      title: '${e['nom']}',
                      sub: '${e['classe']} • Moyenne ${(e['moyenne'] as num).toStringAsFixed(2)}/20',
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DetailPage('${e['id']}', '${e['nom']}', '${e['classe']}')),
                      ).then((_) => reload()),
                    ),
                  _sectionTitle('3 absences non justifiées ou plus', Icons.event_busy, const Color(0xFFC97A00)),
                  if (abs.isEmpty)
                    const Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, 8), child: Text('Aucune alerte d’absentéisme.', style: TextStyle(color: Colors.grey))),
                  for (final e in abs)
                    tile(
                      leading: CircleAvatar(
                        backgroundColor: yellow,
                        foregroundColor: ink,
                        child: Text('${e['absencesNonJustifiees']}', style: const TextStyle(fontWeight: FontWeight.w900)),
                      ),
                      title: '${e['nom']}',
                      sub: '${e['classe']} • ${e['absencesNonJustifiees']} absences non justifiées',
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DetailPage('${e['id']}', '${e['nom']}', '${e['classe']}')),
                      ).then((_) => reload()),
                    ),
                ]),
              );
            },
            onRetry: reload,
          ),
        ),
      ]);
}
