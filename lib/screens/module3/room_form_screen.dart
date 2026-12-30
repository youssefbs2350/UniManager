import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../theme/app_theme.dart';

class RoomFormScreen extends StatefulWidget {
  final RoomModel? roomToEdit;

  const RoomFormScreen({super.key, this.roomToEdit});

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  late TextEditingController _codeCtrl;
  late TextEditingController _nomCtrl;
  late TextEditingController _batimentCtrl;
  late TextEditingController _capaciteCtrl;
  late TextEditingController _equipementsCtrl;

  RoomType _selectedType = RoomType.salle_cours;
  bool _disponible = true;

  bool get isEditing => widget.roomToEdit != null;

  @override
  void initState() {
    super.initState();
    final r = widget.roomToEdit;
    _codeCtrl = TextEditingController(text: r?.code ?? '');
    _nomCtrl = TextEditingController(text: r?.nom ?? '');
    _batimentCtrl = TextEditingController(text: r?.batiment ?? 'Bâtiment A');
    _capaciteCtrl =
        TextEditingController(text: r != null ? r.capacite.toString() : '35');
    _equipementsCtrl =
        TextEditingController(text: r?.equipements.join(', ') ?? 'Vidéoprojecteur');
    _selectedType = r?.type ?? RoomType.salle_cours;
    _disponible = r?.disponible ?? true;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nomCtrl.dispose();
    _batimentCtrl.dispose();
    _capaciteCtrl.dispose();
    _equipementsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final cap = int.tryParse(_capaciteCtrl.text.trim()) ?? 0;
    final equips = _equipementsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final model = RoomModel(
      id: isEditing
          ? widget.roomToEdit!.id
          : 'room_${DateTime.now().millisecondsSinceEpoch}',
      code: _codeCtrl.text.trim().toUpperCase(),
      nom: _nomCtrl.text.trim(),
      batiment: _batimentCtrl.text.trim(),
      type: _selectedType,
      capacite: cap,
      equipements: equips,
      disponible: _disponible,
    );

    try {
      if (isEditing) {
        await _repo.updateRoom(model);
      } else {
        await _repo.addRoom(model);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(isEditing ? 'Salle mise à jour' : 'Salle créée avec succès'),
            backgroundColor: AppTheme.statusActive,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.statusError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier la salle' : 'Nouvelle Salle'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon:
                Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
            label: Text(
              'Enregistrer',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Code salle *',
                      hintText: 'Ex: A101',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Code requis'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _capaciteCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Capacité *',
                      prefixIcon: Icon(Icons.chair_alt_outlined),
                    ),
                    validator: (v) {
                      final val = int.tryParse((v ?? '').trim());
                      if (val == null || val <= 0) return 'Capacité > 0';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nomCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom complet de la salle *',
                hintText: 'Ex: Labo Info 01',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nom obligatoire' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _batimentCtrl,
              decoration: const InputDecoration(
                labelText: 'Bâtiment *',
                hintText: 'Ex: Bâtiment A',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Bâtiment obligatoire'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<RoomType>(
              initialValue: _selectedType,
              decoration: const InputDecoration(
                labelText: 'Type de salle',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: RoomType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _equipementsCtrl,
              decoration: const InputDecoration(
                labelText: 'Équipements (séparés par des virgules)',
                hintText: 'Vidéoprojecteur, 30 PC, Tableau Blanc',
                prefixIcon: Icon(Icons.devices_outlined),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Salle disponible pour la planification',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'Désactiver en cas de maintenance ou réservation exceptionnelle'),
              value: _disponible,
              onChanged: (val) => setState(() => _disponible = val),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(isEditing ? 'Mettre à jour' : 'Créer la salle'),
            ),
          ],
        ),
      ),
    );
  }
}
