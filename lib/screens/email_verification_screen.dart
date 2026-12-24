import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_repository.dart';
import '../services/student_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_shell.dart';
import '../widgets/otp_code_input.dart';
import 'main_navigation_screen.dart';

class EmailVerificationScreen extends StatefulWidget {
  final String email;
  final String? initialDevCode;
  final String? infoMessage;

  const EmailVerificationScreen({
    super.key,
    required this.email,
    this.initialDevCode,
    this.infoMessage,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _authRepo = AuthRepository();

  String _code = '';
  String? _externalFillCode;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorMessage;
  String? _devCode;
  int _cooldownSeconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _devCode = widget.initialDevCode;
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _verifyCode([String? completedCode]) async {
    final codeToVerify = (completedCode ?? _code).trim();
    if (codeToVerify.length != 6) {
      setState(() => _errorMessage = 'Saisissez les 6 chiffres du code.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await _authRepo.verifyEmail(widget.email, codeToVerify);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    } on ApiBusinessException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Erreur lors de la vérification : $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _resendCode() async {
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final res = await _authRepo.resendVerificationCode(widget.email);
      if (!mounted) return;
      setState(() => _devCode = res.devCode);
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppTheme.statusActive,
        ),
      );
    } on ApiBusinessException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Erreur lors du renvoi : $e');
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Vérification de l\'email',
      subtitle: 'Un code à 6 chiffres a été envoyé à ${widget.email}',
      badgeText: 'SÉCURITÉ • VÉRIFICATION EMAIL',
      showBackButton: true,
      maxWidth: 440,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_devCode != null && _devCode!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.secondaryCyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.secondaryCyan.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mark_email_read_outlined,
                      color: AppTheme.secondaryCyan, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Code de vérification (Mode Démo local)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryCyan,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _devCode!,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _externalFillCode = _devCode!;
                        _code = _devCode!;
                      });
                    },
                    child: const Text('Remplir'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.statusError.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.statusError.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppTheme.statusError, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: AppTheme.statusError,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          OtpCodeInput(
            externalValue: _externalFillCode,
            onChanged: (val) => _code = val,
            onCompleted: (val) => _verifyCode(val),
          ),
          const SizedBox(height: 22),

          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : () => _verifyCode(),
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_outlined),
              label: Text(
                _isSubmitting ? 'Vérification...' : 'Vérifier et activer',
              ),
            ),
          ),
          const SizedBox(height: 14),

          Center(
            child: _cooldownSeconds > 0
                ? Text(
                    'Renvoyer un code dans $_cooldownSeconds s',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  )
                : TextButton.icon(
                    onPressed: _isResending ? null : _resendCode,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Renvoyer le code'),
                  ),
          ),
        ],
      ),
    );
  }
}
