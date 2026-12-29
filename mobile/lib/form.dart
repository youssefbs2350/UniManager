import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

class EditForm extends StatefulWidget {
  final String etudiantId, classe, path;
  final Map? item;
  const EditForm(this.etudiantId, this.classe, this.path, this.item, {super.key});
  @override
  State<EditForm> createState() => _FormState();
}

class _FormState extends State<EditForm> {
  static const _types = ['DS', 'TP', 'Examen'];
  static const _semestres = ['S1', 'S2'];

  final key = GlobalKey<FormState>();
  late final valeur = TextEditingController(text: widget.item?['valeur']?.toString() ?? '');
  late final coef = TextEditingController(text: (widget.item?['coefficient'] ?? 1).toString());
  late String type = _types.contains(widget.item?['type']) ? '${widget.item!['type']}' : 'DS';
  late String semestre = _semestres.contains(widget.item?['semestre']) ? '${widget.item!['semestre']}' : 'S1';
  late String date = (widget.item?['date'] as String?)?.isNotEmpty == true
      ? '${widget.item!['date']}'
      : DateTime.now().toIso8601String().substring(0, 10);
  late bool justifiee = widget.item?['justifiee'] ?? false;
  late Future<List> matieresFuture =
      api('GET', '/matieres?classe=${Uri.encodeQueryComponent(widget.classe)}').then((v) => v as List);

  String? selectedMatiere;
  bool isLegacyMatiere = false;
  bool initialized = false;
  bool saving = false;

  bool get isNote => widget.path == '/notes';

  @override
  void initState() {
    super.initState();
    final existing = widget.item?['matiere'] as String?;
    if (existing != null && existing.isNotEmpty) {
      selectedMatiere = existing;
    }
  }

  @override
  void dispose() {
    valeur.dispose();
    coef.dispose();
    super.dispose();
  }

  double? number(String s) => double.tryParse(s.replaceAll(',', '.'));

  void _initMatiereSelection(List matieres) {
    if (initialized) return;
    initialized = true;
    final names = matieres.map((m) => '${m['nom']}').toList();
    if (selectedMatiere != null && selectedMatiere!.isNotEmpty) {
      final idx = matieres.indexWhere((m) => '${m['nom']}'.toLowerCase() == selectedMatiere!.toLowerCase());
      if (idx >= 0) {
        selectedMatiere = '${matieres[idx]['nom']}';
        coef.text = '${matieres[idx]['coefficient']}';
        isLegacyMatiere = false;
      } else {
        isLegacyMatiere = true;
      }
    } else if (names.isNotEmpty) {
      selectedMatiere = names.first;
      coef.text = '${matieres.first['coefficient']}';
      isLegacyMatiere = false;
    }
  }

  void _onMatiereChanged(String? val, List matieres) {
    if (val == null) return;
    setState(() {
      selectedMatiere = val;
      final idx = matieres.indexWhere((m) => '${m['nom']}' == val);
      if (idx >= 0) {
        coef.text = '${matieres[idx]['coefficient']}';
        isLegacyMatiere = false;
      } else {
        isLegacyMatiere = true;
      }
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(date) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d != null && mounted) setState(() => date = d.toIso8601String().substring(0, 10));
  }

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    if (selectedMatiere == null || selectedMatiere!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une matière.')));
      return;
    }
    setState(() => saving = true);
    final body = <String, dynamic>{
      'etudiantId': widget.etudiantId,
      'matiere': selectedMatiere!.trim(),
      'date': date,
      if (isNote) 'valeur': number(valeur.text),
      if (isNote) 'coefficient': number(coef.text),
      if (isNote) 'type': type,
      if (isNote) 'semestre': semestre,
      if (!isNote) 'justifiee': justifiee,
    };
    try {
      final id = widget.item?['id'];
      await api(id == null ? 'POST' : 'PUT', id == null ? widget.path : '${widget.path}/$id', body);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showDialog(context: context, builder: (_) => AlertDialog(content: Text('Enregistrement impossible.\n${e.message}')));
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showDialog(context: context, builder: (_) => AlertDialog(content: Text('Enregistrement impossible. $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: FutureBuilder<List>(
          future: matieresFuture,
          builder: (_, snap) {
            if (snap.hasError) {
              return SizedBox(
                height: 220,
                child: errorState(snap.error, onRetry: () => setState(() {
                  matieresFuture = api('GET', '/matieres?classe=${Uri.encodeQueryComponent(widget.classe)}').then((v) => v as List);
                })),
              );
            }
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
            }
            final matieres = snap.data ?? [];
            _initMatiereSelection(matieres);

            final options = <DropdownMenuItem<String>>[
              for (final m in matieres)
                DropdownMenuItem(value: '${m['nom']}', child: Text('${m['nom']} (coef ${m['coefficient']})')),
            ];
            if (selectedMatiere != null && !matieres.any((m) => '${m['nom']}' == selectedMatiere)) {
              options.insert(
                0,
                DropdownMenuItem(value: selectedMatiere, child: Text('$selectedMatiere (existante)')),
              );
            }

            return Form(
              key: key,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    widget.item == null
                        ? (isNote ? 'Nouvelle note' : 'Nouvelle absence')
                        : (isNote ? 'Modifier la note' : 'Modifier l’absence'),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: options.any((o) => o.value == selectedMatiere) ? selectedMatiere : null,
                    decoration: const InputDecoration(labelText: 'Matière'),
                    items: options,
                    onChanged: (v) => _onMatiereChanged(v, matieres),
                    validator: (v) => v == null || v.isEmpty ? 'Choisissez une matière' : null,
                  ),
                  if (isNote) ...[
                    Row(children: [
                      Expanded(
                        child: TextFormField(
                          controller: valeur,
                          decoration: const InputDecoration(labelText: 'Note sur 20'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (s) {
                            final n = number(s ?? '');
                            return n == null || n < 0 || n > 20 ? 'Valeur invalide (0 à 20)' : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: coef,
                          readOnly: !isLegacyMatiere,
                          decoration: InputDecoration(
                            labelText: isLegacyMatiere ? 'Coefficient' : 'Coef (auto)',
                            suffixIcon: isLegacyMatiere ? null : const Icon(Icons.lock_outline, size: 18),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (s) {
                            final n = number(s ?? '');
                            return n == null || n <= 0 || n > 10 ? 'Coef invalide' : null;
                          },
                        ),
                      ),
                    ]),
                    Row(children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: type,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: [for (final t in _types) DropdownMenuItem(value: t, child: Text(t))],
                          onChanged: (v) {
                            if (v != null) setState(() => type = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: semestre,
                          decoration: const InputDecoration(labelText: 'Semestre'),
                          items: [for (final s in _semestres) DropdownMenuItem(value: s, child: Text(s))],
                          onChanged: (v) {
                            if (v != null) setState(() => semestre = v);
                          },
                        ),
                      ),
                    ]),
                  ],
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Date : $date'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: _pickDate,
                  ),
                  if (!isNote)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Justifiée'),
                      value: justifiee,
                      onChanged: (v) => setState(() => justifiee = v),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white),
                    onPressed: saving ? null : save,
                    child: const Text('Enregistrer'),
                  ),
                ]),
              ),
            );
          },
        ),
      );
}
