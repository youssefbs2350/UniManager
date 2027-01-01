import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/student_api_service.dart';
import '../services/student_repository.dart';
import '../services/user_session_controller.dart';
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
          'Bonjour ! Je suis l\'assistant IA d\'UniManager (propulsé par Google Gemini). Posez-moi n\'importe quelle question sur vos étudiants, classements, risques de décrochage, ou demandez-moi un bilan pédagogique.'
    }
  ];
  bool _isLoadingChat = false;
  String _providerLabel = 'Google Gemini (Backend)';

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
    String provider = 'Google Gemini';
    try {
      final res = await _api.askAiChat(question);
      reply = (res['answer'] ?? '').toString();
      provider = (res['provider'] ?? 'Gemini').toString();
    } catch (e) {
      reply =
          'Le backend Spring Boot ne répond pas sur le port 8081. Vérifiez que le serveur backend est démarré.';
      provider = 'hors-ligne';
    }

    if (mounted) {
      setState(() {
        _providerLabel = provider;
        _messages.add({'sender': 'ai', 'text': reply});
        _isLoadingChat = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([_repo, UserSessionController()]),
      builder: (context, _) {
        final session = UserSessionController();
        final allStudents = _repo.activeDirectoryStudents;
        final students = session.isStudentOnly
            ? allStudents.where((s) => s.id == session.studentId).toList()
            : allStudents;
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
            automaticallyImplyLeading: false,
            title: const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.secondaryCyan),
                SizedBox(width: 8),
                Text('Assistant IA UniManager'),
              ],
            ),
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Assistant Gemini'),
                Tab(icon: Icon(Icons.analytics_outlined), text: 'Scoring Risque'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Onglet 1 : Chat IA Gemini centré
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryCyan.withValues(alpha: 0.08),
                          border: Border(
                            bottom: BorderSide(
                              color:
                                  AppTheme.secondaryCyan.withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bolt_rounded,
                                size: 15, color: AppTheme.secondaryCyan),
                            const SizedBox(width: 6),
                            Text(
                              'Moteur : $_providerLabel',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.secondaryCyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: session.isStudentOnly
                              ? [
                                  _quickChip('Analyse mon profil académique'),
                                  const SizedBox(width: 8),
                                  _quickChip('Comment améliorer ma moyenne ?'),
                                  const SizedBox(width: 8),
                                  _quickChip(
                                      'Conseils pour réussir mon semestre'),
                                ]
                              : [
                                  _quickChip(
                                      'Compare les alternants et les initiaux'),
                                  const SizedBox(width: 8),
                                  _quickChip(
                                      'Rédige un email d\'alerte pour les étudiants à risque'),
                                  const SizedBox(width: 8),
                                  _quickChip(
                                      'Qui est le major et quel est son parcours ?'),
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
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                mainAxisAlignment: isUser
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isUser) ...[
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: AppTheme.secondaryCyan
                                          .withValues(alpha: 0.14),
                                      child: const Icon(Icons.auto_awesome,
                                          size: 16,
                                          color: AppTheme.secondaryCyan),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 620),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: isUser
                                              ? AppTheme.primaryBlue
                                              : (isDark
                                                  ? AppTheme.cardDark
                                                  : Colors.white),
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(18),
                                            topRight: const Radius.circular(18),
                                            bottomLeft:
                                                Radius.circular(isUser ? 18 : 4),
                                            bottomRight:
                                                Radius.circular(isUser ? 4 : 18),
                                          ),
                                          border: isUser
                                              ? null
                                              : Border.all(
                                                  color: isDark
                                                      ? AppTheme.cardBorderDark
                                                      : AppTheme.cardBorder),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                  alpha: isDark ? 0.18 : 0.04),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: SelectableText(
                                          msg['text'] ?? '',
                                          style: TextStyle(
                                            color: isUser ? Colors.white : null,
                                            fontSize: 13.5,
                                            height: 1.45,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      if (_isLoadingChat)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: LinearProgressIndicator(),
                        ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _chatController,
                                  onSubmitted: _sendMessage,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Posez une question sur les étudiants, notes ou planning...',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  padding: const EdgeInsets.all(14),
                                  backgroundColor: AppTheme.primaryBlue,
                                ),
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
                ),
              ),

              // Onglet 2 : Scoring & Détection de décrochage
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1380),
                  child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: session.isStudentOnly
                              ? 'Ma Moyenne'
                              : 'Moyenne Globale',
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
                      if (!session.isStudentOnly) ...[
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
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    session.isStudentOnly
                        ? 'Mon scoring académique personnel'
                        : 'Analyse prédictive par étudiant',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...students.map((s) => _buildPredictionCard(s, isDark)),
                ],
                  ),
                ),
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
