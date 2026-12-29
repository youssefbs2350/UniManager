import 'package:flutter/material.dart';
import 'api.dart';
import 'auth/auth_service.dart';
import 'auth/login_page.dart';
import 'dashboard_page.dart';
import 'detail.dart';
import 'emploi/aujourdhui_page.dart';
import 'ui.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.instance.init();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Notes & Absences',
    theme: ThemeData(
      colorSchemeSeed: ink,
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(backgroundColor: ink, foregroundColor: Colors.white),
    ),
    home: const AuthGate(),
  ));
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AuthService.instance,
        builder: (_, __) {
          if (!AuthService.instance.isInitialized) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return AuthService.instance.isAuthenticated ? const HomeShell() : const LoginPage();
        },
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Déconnexion',
              icon: const Icon(Icons.logout),
              onPressed: () => AuthService.instance.logout(),
            ),
          ],
        ),
        body: IndexedStack(
          index: _index,
          children: const [
            ClassesPage(),
            AujourdhuiPage(),
            DashboardPage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.school), label: 'Classes'),
            NavigationDestination(icon: Icon(Icons.today), label: 'Aujourd’hui'),
            NavigationDestination(icon: Icon(Icons.dashboard), label: 'Tableau de bord'),
          ],
        ),
      );
}

class ClassesPage extends StatefulWidget {
  const ClassesPage({super.key});
  @override
  State<ClassesPage> createState() => _ClassesState();
}

class _ClassesState extends State<ClassesPage> {
  late Future<List> future = api('GET', '/classes').then((v) => v as List);
  final _searchCtrl = TextEditingController();
  String _query = '';
  Future<List>? _searchFuture;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void reload() => setState(() {
        future = api('GET', '/classes').then((v) => v as List);
      });

  void _onSearch(String value) {
    final trimmed = value.trim();
    setState(() {
      _query = trimmed;
      if (trimmed.isEmpty) {
        _searchFuture = null;
      } else {
        _searchFuture = api('GET', '/etudiants?q=${Uri.encodeQueryComponent(trimmed)}').then((v) => v as List);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user;
    return Column(children: [
      header('Mes classes', user == null ? 'Choisissez une classe' : 'Bonjour, ${user.nom}'),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: TextField(
          controller: _searchCtrl,
          onChanged: _onSearch,
          decoration: InputDecoration(
            hintText: 'Rechercher un étudiant...',
            prefixIcon: const Icon(Icons.search, color: ink),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearch('');
                    },
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
      ),
      Expanded(
        child: _searchFuture != null
            ? load<List>(
                _searchFuture!,
                (l) => ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                  for (final e in l)
                    tile(
                      leading: CircleAvatar(
                        backgroundColor: ink,
                        foregroundColor: Colors.white,
                        child: Text('${e['nom']}'[0]),
                      ),
                      title: '${e['nom']}',
                      sub: '${e['classe']}',
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DetailPage('${e['id']}', '${e['nom']}', '${e['classe']}')),
                      ),
                    ),
                ]),
                onRetry: () => _onSearch(_query),
              )
            : load<List>(
                future,
                (l) => ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                  for (final c in l)
                    tile(
                      leading: const CircleAvatar(backgroundColor: yellow, child: Icon(Icons.school, color: ink)),
                      title: '$c',
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EtudiantsPage('$c'))),
                    ),
                ]),
                onRetry: reload,
              ),
      ),
    ]);
  }
}

class EtudiantsPage extends StatefulWidget {
  final String classe;
  const EtudiantsPage(this.classe, {super.key});
  @override
  State<EtudiantsPage> createState() => _EtudiantsState();
}

class _EtudiantsState extends State<EtudiantsPage> {
  late Future<List> future =
      api('GET', '/etudiants?classe=${Uri.encodeQueryComponent(widget.classe)}').then((v) => v as List);

  void reload() => setState(() {
        future = api('GET', '/etudiants?classe=${Uri.encodeQueryComponent(widget.classe)}').then((v) => v as List);
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Column(children: [
          header(widget.classe, 'Touchez un étudiant pour saisir'),
          Expanded(
            child: load<List>(
              future,
              (l) => ListView(children: [
                for (final e in l)
                  tile(
                    leading: CircleAvatar(
                      backgroundColor: ink,
                      foregroundColor: Colors.white,
                      child: Text('${e['nom']}'[0]),
                    ),
                    title: '${e['nom']}',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DetailPage('${e['id']}', '${e['nom']}', widget.classe)),
                    ),
                  ),
              ]),
              onRetry: reload,
            ),
          ),
        ]),
      );
}
