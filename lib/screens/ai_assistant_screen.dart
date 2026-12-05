import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/api_config.dart';
import '../services/student_api_service.dart';
import '../services/student_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/stat_card.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StudentRepository _repo = StudentRepository();
  final StudentApiService _api = StudentApiService();
  final ThemeController _themeController = ThemeController();
  final TextEditingController _chatController = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'sender': 'ai',
      'text':
          'Bonjour ! Je suis l\'assistant IA d\'UniManager. Posez-moi une question sur les étudiants, les classements, les risques de décrochage ou l\'alternance.'
    }
  ];
  bool _isLoadingChat = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    final question = text.trim();
    if (question.isEmpty) return;

    setState(() {
      _messages.add({'sender': 'user', 'text': question});
      _isLoadingChat = true;
    });
    _chatController.clear();

    String reply;
    if (ApiConfig.useOnlineBackend) {
      try {
        reply = await _api.askAiChat(question);
      } catch (_) {
        reply = _localAiAnswer(question);
      }
    } else {
      reply = _localAiAnswer(question);
    }

    if (mounted) {
      setState(() {
        _messages.add({'sender': 'ai', 'text': reply});
        _isLoadingChat = false;
      });
    }
  }

  String _localAiAnswer(String question) {
    final q = question.toLowerCase();
    final students = _repo.activeDirectoryStudents;

    if (q.contains('alternant')) {
      return 'Il y a actuellement ${_repo.alternantCount} étudiant(s) en alternance (préfixe ALTERNANT) sur ${students.length} dossiers actifs.';
    } else if (q.contains('major') ||
        q.contains('meilleur') ||
        q.contains('classement')) {
      Student? top;
      double bestAvg = -1;
      for (final s in students) {
        final avg = s.latestAverage ?? -1;
        if (avg > bestAvg) {
          bestAvg = avg;
          top = s;
        }
      }
      if (top != null && top.historique.isNotEmpty) {
        final rec = top.historique.last;
        return 'Le meilleur profil actuel est ${top.nomComplet} (${top.matricule}) avec ${rec.average.toStringAsFixed(2)}/20'
            '${rec.rank != null ? " (Rang ${rec.rank}/${rec.totalStudents})" : ""}.';
      }
      return 'Aucun relevé de notes publié pour calculer le classement.';
    } else if (q.contains('risque') ||
        q.contains('difficulté') ||
        q.contains('suspendu')) {
      final risky = students.where((s) {
        final avg = s.latestAverage;
        return s.statut == StudentStatus.suspendu ||
            (avg != null && avg < 11.0);
      }).toList();
      if (risky.isEmpty) {
        return 'Aucun étudiant n\'est détecté en risque élevé de décrochage.';
      }
      return '${risky.length} étudiant(s) nécessitent un suivi attentif : ${risky.map((s) => "${s.nomComplet} (${s.matricule})").join(", ")}.';
    } else {
      return 'Analyse UniManager IA : ${students.length} étudiants suivis (${_repo.inProgressCount} en cours, ${_repo.graduatedCount} diplômés, ${_repo.suspendedCount} suspendus).';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final students = _repo.activeDirectoryStudents;
        final atRisk = students.where((s) {
          final avg = s.latestAverage;
          return s.statut == StudentStatus.suspendu ||
              (avg != null && avg < 10.5);
        }).length;

        final withAvg = students.where((s) => s.latestAverage != null).toList();
        final globalAvg = withAvg.isEmpty
            ? 0.0
            : withAvg
                    .map((s) => s.latestAverage!)
                    .reduce((a, b) => a + b) /
                withAvg.length;

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.secondaryCyan),
                SizedBox(width: 8),
                Text('Module IA UniManager'),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _themeController.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                tooltip: _themeController.isDarkMode ? 'Mode Jour' : 'Mode Nuit',
                onPressed: () => _themeController.toggleTheme(),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.analytics_outlined), text: 'Prédictions'),
                Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Assistant IA'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Onglet 1 : Prédictions & Détection de décrochage
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: 'Moyenne Globale',
                          value: '${globalAvg.toStringAsFixed(1)}/20',
                          icon: Icons.trending_up_rounded,
                          color: AppTheme.statusActive,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatCard(
                          title: 'À Risque',
                          value: '$atRisk',
                          icon: Icons.warning_amber_rounded,
                          color: AppTheme.statusError,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatCard(
                          title: 'Alternants',
                          value: '${_repo.alternantCount}',
                          icon: Icons.work_outline_rounded,
                          color: AppTheme.secondaryCyan,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Analyse prédictive par étudiant',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...students.map((s) => _buildPredictionCard(s, isDark)),
                ],
              ),

              // Onglet 2 : Assistant IA Conversationnel
              Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(
                      children: [
                        _quickChip('Qui est major de promotion ?'),
                        const SizedBox(width: 8),
                        _quickChip('Quels étudiants sont à risque ?'),
                        const SizedBox(width: 8),
                        _quickChip('Combien d\'alternants ?'),
                        const SizedBox(width: 8),
                        _quickChip('Résumé global'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final isUser = msg['sender'] == 'user';
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            constraints: const BoxConstraints(maxWidth: 320),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? AppTheme.primaryBlue
                                  : (isDark
                                      ? AppTheme.cardDark
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: isUser
                                  ? null
                                  : Border.all(
                                      color: isDark
                                          ? AppTheme.cardBorderDark
                                          : AppTheme.cardBorder),
                            ),
                            child: Text(
                              msg['text'] ?? '',
                              style: TextStyle(
                                color: isUser ? Colors.white : null,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_isLoadingChat)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: LinearProgressIndicator(),
                    ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _chatController,
                              onSubmitted: _sendMessage,
                              decoration: const InputDecoration(
                                hintText: 'Poser une question à l\'IA...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: () =>
                                _sendMessage(_chatController.text),
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickChip(String prompt) {
    return ActionChip(
      avatar: const Icon(Icons.auto_awesome, size: 15),
      label: Text(prompt, style: const TextStyle(fontSize: 12)),
      onPressed: () => _sendMessage(prompt),
    );
  }

  Widget _buildPredictionCard(Student s, bool isDark) {
    final avg = s.latestAverage ?? 12.5;
    String risk;
    double prob;
    Color color;
    String advice;

    if (s.statut == StudentStatus.suspendu) {
      risk = 'Risque Élevé';
      prob = 0.35;
      color = AppTheme.statusError;
      advice = 'Entretien pédagogique urgent et plan de réintégration requis.';
    } else if (avg < 10.5) {
      risk = 'Risque Modéré';
      prob = 0.62;
      color = AppTheme.statusSuspended;
      advice = 'Tutorat ciblé recommandé dans les matières principales.';
    } else if (avg >= 15.0) {
      risk = 'Risque Faible';
      prob = 0.96;
      color = AppTheme.statusActive;
      advice = 'Profil d\'excellence : éligible aux bourses de mérite.';
    } else {
      risk = 'Risque Faible';
      prob = 0.84;
      color = AppTheme.secondaryCyan;
      advice = 'Progression régulière. Maintenir le rythme actuel.';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${s.nomComplet} (${s.matricule})',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    risk,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: prob,
                      minHeight: 7,
                      color: color,
                      backgroundColor: color.withOpacity(0.15),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${(prob * 100).round()}% réussite',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              advice,
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
