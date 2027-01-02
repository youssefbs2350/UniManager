import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/auth_user_model.dart';
import '../models/module5_models.dart';
import '../services/api_config.dart';
import '../services/auth_repository.dart';
import '../services/student_api_service.dart';
import '../services/student_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/otp_code_input.dart';
import '../widgets/stat_card.dart';
import 'login_screen.dart';

class AdminAuthScreen extends StatefulWidget {
  const AdminAuthScreen({super.key});

  @override
  State<AdminAuthScreen> createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends State<AdminAuthScreen>
    with SingleTickerProviderStateMixin {
  final AuthRepository _authRepo = AuthRepository();
  final StudentRepository _studentRepo = StudentRepository();

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _auditSearchController = TextEditingController();
  UserRole? _roleFilter;
  String _auditActionFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: _authRepo.isAdmin ? 4 : 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _authRepo.refreshSessions();
      _authRepo.refreshFilieres();
      if (_authRepo.isAdmin) {
        _authRepo.refreshUsers();
        _authRepo.refreshAuditLogs();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _auditSearchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.statusError : AppTheme.statusActive,
      ),
    );
  }

  Future<void> _logout() async {
    _authRepo.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.single.bytes == null) return;
      final file = result.files.single;
      await _authRepo.uploadAndSetAvatar(file.bytes!, file.name);
      _showSnackBar('Photo de profil mise à jour.');
    } catch (e) {
      _showSnackBar('Upload photo impossible en mode local : $e',
          isError: true);
    }
  }

  Future<void> _showTwoFactorSetupDialog() async {
    try {
      final setup = await _authRepo.setupTwoFactor();
      if (!mounted) return;
      String otpCode = '';

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Activer la 2FA (Authenticator)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Ajoutez cette clé secrète dans Google Authenticator ou Microsoft Authenticator :',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryCyan.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          setup.secret,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: setup.secret));
                          _showSnackBar('Clé 2FA copiée.');
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '2. Saisissez le code à 6 chiffres généré :',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                OtpCodeInput(onChanged: (val) => otpCode = val),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await _authRepo.enableTwoFactor(otpCode);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnackBar('Double authentification (2FA) activée !');
                } on ApiBusinessException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text('Activer 2FA'),
            ),
          ],
        ),
      );
    } on ApiBusinessException catch (e) {
      _showSnackBar(e.message, isError: true);
    }
  }

  void _showPinSetupDialog() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verrouillage rapide par PIN'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Code PIN à 4 chiffres',
            hintText: 'ex: 1234',
          ),
        ),
        actions: [
          if (_authRepo.hasAppPin)
            TextButton(
              onPressed: () async {
                await _authRepo.setAppPin(null);
                if (ctx.mounted) Navigator.pop(ctx);
                _showSnackBar('Verrouillage PIN désactivé.');
              },
              child: const Text('Désactiver',
                  style: TextStyle(color: AppTheme.statusError)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (pinCtrl.text.trim().length != 4) {
                _showSnackBar('Le code PIN doit contenir 4 chiffres.',
                    isError: true);
                return;
              }
              await _authRepo.setAppPin(pinCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              _showSnackBar('Code PIN enregistré.');
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(AuthUser user) {
    final formKey = GlobalKey<FormState>();
    final nomCtrl = TextEditingController(text: user.nom);
    final prenomCtrl = TextEditingController(text: user.prenom);
    final telCtrl = TextEditingController(text: user.telephone ?? '');
    final deptCtrl = TextEditingController(text: user.departement ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier mon profil'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: prenomCtrl,
                  decoration: const InputDecoration(labelText: 'Prénom *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(labelText: 'Nom *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: telCtrl,
                  decoration: const InputDecoration(labelText: 'Téléphone'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: deptCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Département / Filière'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await _authRepo.updateProfile(
                  nom: nomCtrl.text,
                  prenom: prenomCtrl.text,
                  telephone: telCtrl.text,
                  departement: deptCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showSnackBar('Profil mis à jour avec succès.');
              } on ApiBusinessException catch (e) {
                _showSnackBar(e.message, isError: true);
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Changer le mot de passe'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Mot de passe actuel *'),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Nouveau mot de passe *'),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Minimum 6 caractères'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Confirmer le mot de passe *'),
                  validator: (v) => (v != newCtrl.text)
                      ? 'Les mots de passe ne correspondent pas'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await _authRepo.changePassword(
                  currentPassword: currentCtrl.text,
                  newPassword: newCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showSnackBar('Mot de passe modifié avec succès.');
              } on ApiBusinessException catch (e) {
                _showSnackBar(e.message, isError: true);
              }
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _showBulkImportDialog() {
    final csvCtrl = TextEditingController(
      text:
          'Prenom,Nom,Email,Role,Departement\nSara,Idrissi,sara.idrissi@unimanager.edu,ETUDIANT,Génie Logiciel\nTariq,Bennis,tariq.bennis@unimanager.edu,ENSEIGNANT,Cybersécurité',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import CSV en masse'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Format : Prenom,Nom,Email,Role,Departement\n(Mot de passe temporaire : UniTemp@2026)',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: csvCtrl,
                maxLines: 6,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.upload_file),
            label: const Text('Importer'),
            onPressed: () async {
              try {
                final res = await _authRepo.bulkImportCsv(csvCtrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
                _showSnackBar(
                  '${res.created} compte(s) créé(s), ${res.skipped} ignoré(s).',
                );
              } on ApiBusinessException catch (e) {
                _showSnackBar(e.message, isError: true);
              }
            },
          ),
        ],
      ),
    );
  }

  void _showFiliereFormDialog({Filiere? existing}) {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final deptCtrl = TextEditingController(text: existing?.departement ?? '');
    final respCtrl = TextEditingController(text: existing?.responsable ?? '');
    int duree = existing?.dureeAnnees ?? 3;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null
              ? 'Nouvelle filière'
              : 'Modifier ${existing.code}'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Code * (ex: GL, IAD)'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Code obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nomCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nom de la filière *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nom obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: deptCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Département *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Département obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: duree,
                    decoration:
                        const InputDecoration(labelText: 'Durée (en années)'),
                    items: [1, 2, 3, 4, 5]
                        .map((y) => DropdownMenuItem(
                              value: y,
                              child: Text('$y an${y > 1 ? 's' : ''}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => duree = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: respCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Responsable'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final f = Filiere(
                  id: existing?.id ?? '',
                  code: codeCtrl.text.trim().toUpperCase(),
                  nom: nomCtrl.text.trim(),
                  departement: deptCtrl.text.trim(),
                  dureeAnnees: duree,
                  responsable: respCtrl.text.trim(),
                );
                try {
                  if (existing == null) {
                    await _authRepo.createFiliere(f);
                  } else {
                    await _authRepo.updateFiliere(f);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnackBar('Filière enregistrée.');
                } on ApiBusinessException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeRoleDialog(AuthUser user) {
    UserRole selected = user.role;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Rôle de ${user.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: UserRole.values
                .map(
                  (r) => ListTile(
                    leading: Icon(r.icon, color: r.color),
                    title: Text(r.label),
                    trailing: selected == r
                        ? Icon(Icons.check_circle, color: r.color)
                        : const Icon(Icons.radio_button_unchecked),
                    onTap: () => setDialogState(() => selected = r),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await _authRepo.updateUserRole(user.id, selected);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnackBar('Rôle mis à jour vers ${selected.label}.');
                } on ApiBusinessException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text('Appliquer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteUser(AuthUser user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce compte ?'),
        content: Text(
          'Voulez-vous vraiment supprimer le compte de ${user.fullName} (${user.email}) ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _authRepo.deleteUser(user.id);
        _showSnackBar('Compte supprimé.');
      } on ApiBusinessException catch (e) {
        _showSnackBar(e.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_authRepo, _studentRepo]),
      builder: (context, _) {
        final user = _authRepo.currentUser;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Admin & Authentification'),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabs: _authRepo.isAdmin
                  ? const [
                      Tab(icon: Icon(Icons.person_outline), text: 'Mon Profil'),
                      Tab(
                        icon: Icon(Icons.admin_panel_settings_outlined),
                        text: 'Comptes',
                      ),
                      Tab(
                          icon: Icon(Icons.analytics_outlined),
                          text: 'Filières & KPIs'),
                      Tab(icon: Icon(Icons.security_outlined), text: 'Audit'),
                    ]
                  : const [
                      Tab(icon: Icon(Icons.person_outline), text: 'Mon Profil'),
                      Tab(
                          icon: Icon(Icons.analytics_outlined),
                          text: 'Filières & KPIs'),
                    ],
            ),
          ),
          body: user == null
              ? Center(
                  child: ElevatedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.login),
                    label: const Text('Se connecter'),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1380),
                    child: TabBarView(
                      controller: _tabController,
                      children: _authRepo.isAdmin
                          ? [
                              _buildProfileTab(user),
                              _buildAccountsTab(),
                              _buildFilieresAndKpisTab(),
                              _buildAuditTab(),
                            ]
                          : [
                              _buildProfileTab(user),
                              _buildFilieresAndKpisTab(),
                            ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildProfileTab(AuthUser user) {
    final avatarUrl = (user.avatarFileId != null && user.avatarFileId!.isNotEmpty)
        ? '${ApiConfig.filesEndpoint}/${user.avatarFileId}'
        : null;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: user.role.color.withValues(alpha: 0.14),
                      backgroundImage:
                          avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null
                          ? Text(
                              user.initials,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: user.role.color,
                              ),
                            )
                          : null,
                    ),
                    InkWell(
                      onTap: _pickAndUploadAvatar,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryBlue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    Chip(
                      avatar: Icon(user.role.icon,
                          size: 16, color: user.role.color),
                      label: Text(
                        user.role.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: user.role.color,
                        ),
                      ),
                      backgroundColor: user.role.color.withValues(alpha: 0.1),
                    ),
                    Chip(
                      avatar: Icon(
                        user.emailVerified
                            ? Icons.mark_email_read_outlined
                            : Icons.mark_email_unread_outlined,
                        size: 16,
                        color: user.emailVerified
                            ? AppTheme.statusActive
                            : AppTheme.statusSuspended,
                      ),
                      label: Text(
                        user.emailVerified ? 'Email vérifié' : 'Non vérifié',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Chip(
                      avatar: Icon(
                        user.twoFactorEnabled
                            ? Icons.phonelink_lock_rounded
                            : Icons.lock_open_rounded,
                        size: 16,
                        color: user.twoFactorEnabled
                            ? AppTheme.statusActive
                            : const Color(0xFF64748B),
                      ),
                      label: Text(
                        user.twoFactorEnabled ? '2FA Actif' : '2FA Inactif',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('Département / Filière'),
                subtitle: Text(user.departement?.isNotEmpty == true
                    ? user.departement!
                    : 'Non renseigné'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Téléphone'),
                subtitle: Text(user.telephone?.isNotEmpty == true
                    ? user.telephone!
                    : 'Non renseigné'),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.phonelink_lock_rounded),
                title: const Text('Double authentification (2FA TOTP)'),
                subtitle: const Text('Google / Microsoft Authenticator'),
                value: user.twoFactorEnabled,
                onChanged: (enable) async {
                  if (enable) {
                    await _showTwoFactorSetupDialog();
                  } else {
                    await _authRepo.disableTwoFactor();
                    _showSnackBar('2FA désactivée.');
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.pin_outlined),
                title: const Text('Verrouillage rapide par PIN'),
                subtitle: Text(
                    _authRepo.hasAppPin ? 'Code PIN configuré' : 'Non configuré'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showPinSetupDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Sessions actives
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.devices_rounded,
                        color: AppTheme.primaryBlue),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Mes sessions actives',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _authRepo.revokeAllSessions();
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      child: const Text(
                        'Tout déconnecter',
                        style: TextStyle(color: AppTheme.statusError),
                      ),
                    ),
                  ],
                ),
                if (_authRepo.sessions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Session actuelle active.',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  )
                else
                  ..._authRepo.sessions.map(
                    (s) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.laptop_mac_rounded, size: 20),
                      title: Text(s.deviceLabel),
                      subtitle: Text(
                        s.lastActiveAt != null
                            ? 'Actif : ${s.lastActiveAt!.toLocal().toString().substring(0, 16)}'
                            : 'Session active',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => _authRepo.revokeSession(s.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showEditProfileDialog(user),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifier profil'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showChangePasswordDialog,
                icon: const Icon(Icons.lock_reset_outlined),
                label: const Text('Mot de passe'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
          onPressed: _logout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Se déconnecter'),
        ),
      ],
    );
  }

  Widget _buildAccountsTab() {
    if (!_authRepo.isAdmin) {
      return _buildRestrictedCard(
        'Accès réservé à l\'Administrateur',
        'Connectez-vous avec un compte Administrateur pour gérer les utilisateurs, déverrouiller les accès, importer via CSV et attribuer les rôles.',
      );
    }

    final filtered = _authRepo.filterUsers(
      role: _roleFilter,
      query: _searchController.text,
    );

    return Column(
      children: [
        SizedBox(
          height: 118,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            children: [
              StatCard(
                title: 'Total Comptes',
                value: '${_authRepo.totalUsersCount}',
                icon: Icons.group_outlined,
                color: AppTheme.primaryBlue,
              ),
              const SizedBox(width: 10),
              StatCard(
                title: 'Actifs',
                value: '${_authRepo.activeUsersCount}',
                icon: Icons.verified_user_outlined,
                color: AppTheme.statusActive,
              ),
              const SizedBox(width: 10),
              StatCard(
                title: 'Admins',
                value: '${_authRepo.adminCount}',
                icon: Icons.admin_panel_settings_outlined,
                color: AppTheme.accentIndigo,
              ),
              const SizedBox(width: 10),
              StatCard(
                title: 'Étudiants',
                value: '${_authRepo.studentUsersCount}',
                icon: Icons.school_outlined,
                color: AppTheme.secondaryCyan,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un compte...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _showBulkImportDialog,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('CSV'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('Tous'),
                  selected: _roleFilter == null,
                  onSelected: (_) => setState(() => _roleFilter = null),
                ),
              ),
              ...UserRole.values.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(r.label),
                    selected: _roleFilter == r,
                    onSelected: (_) => setState(
                      () => _roleFilter = _roleFilter == r ? null : r,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final u = filtered[index];
              final isSelf = u.id == _authRepo.currentUser?.id;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: u.role.color.withValues(alpha: 0.14),
                    child: Text(
                      u.initials,
                      style: TextStyle(
                        color: u.role.color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          u.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (u.locked) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.lock_clock,
                            size: 16, color: AppTheme.statusError),
                      ],
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.email, style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        children: [
                          Text(
                            u.role.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: u.role.color,
                            ),
                          ),
                          Text(
                            u.active ? '• Actif' : '• Désactivé',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: u.active
                                  ? AppTheme.statusActive
                                  : AppTheme.statusError,
                            ),
                          ),
                          Text(
                            u.emailVerified ? '• Vérifié' : '• En attente',
                            style: TextStyle(
                              fontSize: 11,
                              color: u.emailVerified
                                  ? AppTheme.statusActive
                                  : AppTheme.statusSuspended,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (u.locked)
                        IconButton(
                          tooltip: 'Déverrouiller le compte',
                          icon: const Icon(Icons.lock_open_rounded,
                              color: AppTheme.statusSuspended),
                          onPressed: () async {
                            await _authRepo.unlockUser(u.id);
                            _showSnackBar('${u.fullName} déverrouillé.');
                          },
                        ),
                      Switch(
                        value: u.active,
                        onChanged: isSelf
                            ? null
                            : (val) async {
                                try {
                                  await _authRepo.toggleUserStatus(u.id, val);
                                } on ApiBusinessException catch (e) {
                                  _showSnackBar(e.message, isError: true);
                                }
                              },
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'role') {
                            _showChangeRoleDialog(u);
                          } else if (action == 'unlock') {
                            _authRepo.unlockUser(u.id);
                          } else if (action == 'delete') {
                            _confirmDeleteUser(u);
                          }
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'role',
                            child: Text('Changer le rôle'),
                          ),
                          const PopupMenuItem(
                            value: 'unlock',
                            child: Text('Déverrouiller'),
                          ),
                          if (!isSelf)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Supprimer le compte',
                                style: TextStyle(color: AppTheme.statusError),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilieresAndKpisTab() {
    final totalUsers =
        _authRepo.totalUsersCount == 0 ? 1 : _authRepo.totalUsersCount;
    final totalStudents =
        _studentRepo.totalCount == 0 ? 1 : _studentRepo.totalCount;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // KPIs exécutifs
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Indicateurs Clés (KPIs) • Comptes & Étudiants',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                ...UserRole.values.map((role) {
                  final count =
                      _authRepo.users.where((u) => u.role == role).length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(role.label,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600)),
                            Text('$count compte(s)',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: role.color)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: count / totalUsers,
                            minHeight: 7,
                            backgroundColor:
                                role.color.withValues(alpha: 0.12),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(role.color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Étudiants Initial : ${_studentRepo.totalCount - _studentRepo.alternantCount}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Alternants : ${_studentRepo.alternantCount} (${(_studentRepo.alternantCount * 100 / totalStudents).round()}%)',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.secondaryCyan),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Filières & Durées de formation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            if (_authRepo.isScolariteOrAdmin)
              ElevatedButton.icon(
                onPressed: () => _showFiliereFormDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter'),
              ),
          ],
        ),
        const SizedBox(height: 10),

        ..._authRepo.filieres.map(
          (f) {
            final studentCount = _studentRepo.activeDirectoryStudents
                .where((s) => s.filiere.toLowerCase() == f.nom.toLowerCase())
                .length;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.12),
                  child: Text(
                    f.code,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
                title: Text(
                  f.nom,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${f.departement} • ${f.dureeAnnees} ans • $studentCount étudiant(s)',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: _authRepo.isScolariteOrAdmin
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _showFiliereFormDialog(existing: f),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: AppTheme.statusError),
                            onPressed: () => _authRepo.deleteFiliere(f.id),
                          ),
                        ],
                      )
                    : null,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAuditTab() {
    if (!_authRepo.isAdmin) {
      return _buildRestrictedCard(
        'Journal d\'audit réservé à l\'Administrateur',
        'Consultez les tentatives de connexion, verrouillages de compte et changements de rôles avec un compte Administrateur.',
      );
    }

    final query = _auditSearchController.text.trim().toLowerCase();
    final logs = _authRepo.auditLogs.where((l) {
      final matchesAction =
          _auditActionFilter == 'ALL' || l.action == _auditActionFilter;
      final matchesQuery = query.isEmpty ||
          l.actorEmail.toLowerCase().contains(query) ||
          l.details.toLowerCase().contains(query) ||
          l.action.toLowerCase().contains(query);
      return matchesAction && matchesQuery;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _auditSearchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Filtrer les logs (email, action)...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Actualiser',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _authRepo.refreshAuditLogs(),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              'ALL',
              'LOGIN_SUCCESS',
              'LOGIN_FAILED',
              'ACCOUNT_LOCKED',
              'ROLE_CHANGED',
              'PASSWORD_RESET',
            ].map((act) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(act == 'ALL' ? 'Tous' : act,
                      style: const TextStyle(fontSize: 11)),
                  selected: _auditActionFilter == act,
                  onSelected: (_) => setState(() => _auditActionFilter = act),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: logs.isEmpty
              ? const Center(
                  child: Text(
                    'Aucun événement d\'audit enregistré pour le moment.',
                    style: TextStyle(color: Color(0xFF64748B)),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: logs.length,
                  itemBuilder: (ctx, i) {
                    final log = logs[i];
                    final isAlert = log.action.contains('FAILED') ||
                        log.action.contains('LOCKED') ||
                        log.action.contains('DELETED');
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          isAlert
                              ? Icons.warning_amber_rounded
                              : Icons.verified_user_outlined,
                          color: isAlert
                              ? AppTheme.statusError
                              : AppTheme.statusActive,
                        ),
                        title: Text(
                          log.action,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        subtitle: Text(
                          '${log.actorEmail} • ${log.details}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          log.timestamp != null
                              ? log.timestamp!
                                  .toLocal()
                                  .toString()
                                  .substring(11, 16)
                              : '',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRestrictedCard(String title, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_person_outlined,
              size: 56,
              color: AppTheme.statusSuspended.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
