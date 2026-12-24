import 'package:flutter/material.dart';
import '../services/auth_repository.dart';
import '../services/student_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/otp_code_input.dart';
import 'main_navigation_screen.dart';

class TwoFactorScreen extends StatefulWidget {
  final String email;

  const TwoFactorScreen({super.key, required this.email});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _authRepo = AuthRepository();
  String _code = '';
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _submit([String? completedCode]) async {
    final codeToVerify = (completedCode ?? _code).trim();
    if (codeToVerify.length != 6) {
      setState(() => _errorMessage = 'Saisissez les 6 chiffres de votre application Authenticator.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await _authRepo.verifyTwoFactorLogin(widget.email, codeToVerify);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    } on ApiBusinessException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Erreur 2FA : $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Double authentification (2FA)',
      subtitle:
          'Saisissez le code à 6 chiffres généré par votre application Authenticator pour ${widget.email}.',
      badgeText: 'SÉCURITÉ TOTP • 2FA',
      showBackButton: true,
      maxWidth: 440,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.statusError.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppTheme.statusError.withValues(alpha: 0.4)),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppTheme.statusError,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          OtpCodeInput(
            onChanged: (val) => _code = val,
            onCompleted: (val) => _submit(val),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : () => _submit(),
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.verified_user_outlined),
              label: Text(_isSubmitting ? 'Vérification...' : 'Valider le code 2FA'),
            ),
          ),
        ],
      ),
    );
  }
}
