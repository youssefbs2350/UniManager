import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_logo.dart';

/// Enveloppe responsive centrée pour les écrans d'authentification.
/// Limite la largeur du formulaire (maxWidth ~ 440-480 px) sur navigateur/desktop
/// tout en restant fluide sur mobile.
class AuthShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final double maxWidth;
  final bool showBackButton;
  final VoidCallback? onBack;
  final String badgeText;

  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.maxWidth = 440,
    this.showBackButton = false,
    this.onBack,
    this.badgeText = 'ACCÈS SÉCURISÉ',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppTheme.cardDark : Colors.white;
    final borderColor =
        isDark ? AppTheme.cardBorderDark : const Color(0xFFE2E8F0);
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final authCard = Container(
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 32 : 24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (showBackButton) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onBack ?? () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryCyan.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 18,
                      color: AppTheme.secondaryCyan,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryCyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppTheme.secondaryCyan,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color:
                  isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF020617),
                    Color(0xFF0F172A),
                    Color(0xFF172554),
                  ]
                : const [
                    Color(0xFF0F172A),
                    Color(0xFF1E293B),
                    AppTheme.primaryBlue,
                  ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -70,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.secondaryCyan.withValues(alpha: 0.14),
                ),
              ),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentIndigo.withValues(alpha: 0.14),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 48 : 20,
                    vertical: 28,
                  ),
                  child: isWide
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1020),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 48),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const UniManagerLogo(
                                        size: 56,
                                        isDarkBackground: true,
                                        subtitle:
                                            'PLATEFORME DE GESTION UNIVERSITAIRE',
                                      ),
                                      const SizedBox(height: 28),
                                      const Text(
                                        'Pilotez la vie académique en un seul espace.',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 30,
                                          fontWeight: FontWeight.w800,
                                          height: 1.2,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        'Dossiers étudiants, emplois du temps interactifs, notes, absences et assistant intelligent réunis dans une interface fluide et sécurisée.',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                          fontSize: 15,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                      _buildFeatureRow(
                                        Icons.school_outlined,
                                        'Parcours, classements & relevés automatisés',
                                      ),
                                      const SizedBox(height: 12),
                                      _buildFeatureRow(
                                        Icons.calendar_month_outlined,
                                        'Planification des salles & détection des conflits',
                                      ),
                                      const SizedBox(height: 12),
                                      _buildFeatureRow(
                                        Icons.auto_awesome_outlined,
                                        'Analyse prédictive & assistant IA intégré',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: maxWidth),
                                child: authCard,
                              ),
                            ],
                          ),
                        )
                      : ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxWidth),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const UniManagerLogo(
                                size: 46,
                                isDarkBackground: true,
                                subtitle: 'GESTION UNIVERSITAIRE',
                              ),
                              const SizedBox(height: 22),
                              authCard,
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.secondaryCyan.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppTheme.secondaryCyan),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
