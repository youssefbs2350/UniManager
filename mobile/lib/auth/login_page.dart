import 'package:flutter/material.dart';
import '../api.dart';
import '../ui.dart';
import 'auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.login(_email.text, _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Erreur inattendue lors de la connexion.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email, String pass) {
    setState(() {
      _email.text = email;
      _password.text = pass;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 36),
            decoration: const BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.only(bottomRight: Radius.circular(48)),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: yellow,
                child: Icon(Icons.school, color: ink, size: 30),
              ),
              SizedBox(height: 16),
              Text('Notes & Absences', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Espace enseignant', style: TextStyle(color: yellow, fontSize: 16)),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Form(
                      key: _formKey,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            const Text('Connexion', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Adresse email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Entrez votre email' : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscure,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _obscure ? 'Afficher' : 'Masquer',
                                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) => v == null || v.isEmpty ? 'Entrez votre mot de passe' : null,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.error_outline, color: red, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(_error!, style: const TextStyle(color: red, fontWeight: FontWeight.w600))),
                                ]),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ink,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Text('Se connecter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Comptes de test', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                            const SizedBox(height: 8),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              ActionChip(
                                avatar: const CircleAvatar(backgroundColor: yellow, child: Icon(Icons.person, size: 16, color: ink)),
                                label: const Text('Karim (DSI 3.1 / 3.2)'),
                                onPressed: () => _fillDemo('prof@ecole.tn', 'prof1234'),
                              ),
                              ActionChip(
                                avatar: const CircleAvatar(backgroundColor: ink, child: Icon(Icons.person, size: 16, color: Colors.white)),
                                label: const Text('Nadia (DSI 3.3)'),
                                onPressed: () => _fillDemo('nadia@ecole.tn', 'nadia1234'),
                              ),
                            ]),
                            const SizedBox(height: 6),
                            const Text('prof@ecole.tn / prof1234  •  nadia@ecole.tn / nadia1234', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
      );
}
