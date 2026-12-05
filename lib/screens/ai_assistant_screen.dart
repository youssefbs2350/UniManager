import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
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
          'Bonjour ! Je suis l\'assistant IA propulsé par Google Gemini. Posez-moi n\'importe quelle question sur vos étudiants, classements, risques de décrochage, ou demandez-moi de rédiger un bilan pédagogique.'
    }
  ];
  bool _isLoadingChat = false;
  String _providerLabel = 'Google Gemini LLM';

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

  void _showApiKeyDialog() {
    final keyController = TextEditingController(text: ApiConfig.geminiApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurer Google Gemini AI'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Collez votre clé API Google Gemini (gratuite sur aistudio.google.com/apikey). Elle est envoyée au backend Spring Boot (ou utilisée directement).',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Clé API Gemini',
                hintText: 'AIzaSy...',
                prefixIcon: Icon(Icons.key),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                ApiConfig.geminiApiKey = keyController.text.trim();
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ApiConfig.geminiApiKey.isNotEmpty
                      ? 'Clé Gemini enregistrée pour cette session'
                      : 'Clé Gemini effacée (utilisation de la clé serveur)'),
                ),
              );
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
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
      // 1. Appel via le backend Spring Boot (/api/ai/chat)
      final res = await _api.askAiChat(question);
      reply = (res['answer'] ?? '').toString();
      provider = (res['provider'] ?? 'Gemini').toString();
    } catch (_) {
      // 2. Si le backend Spring Boot est hors-ligne mais la clé Gemini est renseignée dans l'app
      if (ApiConfig.geminiApiKey.isNotEmpty) {
        reply = await _callGeminiDirect(question);
        provider = 'gemini-3.5-flash-lite (direct)';
      } else {
        reply =
            'Backend Spring Boot hors-ligne et aucune clé Gemini saisie dans l\'application. Cliquez sur l\'icône clé en haut à droite pour saisir votre clé Gemini, ou démarrez le backend Spring Boot.';
        provider = 'hors-ligne';
      }
    }

    if (mounted) {
      setState(() {
        _providerLabel = provider;
        _messages.add({'sender': 'ai', 'text': reply});
        _isLoadingChat = false;
      });
    }
  }

  Future<String> _callGeminiDirect(String question) async {
    final studentsContext = _repo.activeDirectoryStudents.map((s) {
      final rec = s.latestRecord;
      return '- ${s.nomComplet} | ${s.matricule} | ${s.studentType.label} | ${s.filiere} | ${s.niveau} | Année ${s.currentYear}/${s.programDurationYears} | Statut: ${s.statut.label}'
          '${rec != null ? " | Moyenne: ${rec.average}/20 | Rang: ${rec.rank}/${rec.totalStudents} | Mention: ${rec.mention} | Résultat: ${rec.annualResult.label}" : ""}';
    }).join('\n');

    final prompt = '''
Tu es l'assistant IA d'UniManager. Réponds en français de façon précise et concise à partir des données réelles ci-dessous :
$studentsContext

Question : $question
''';

    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${ApiConfig.geminiApiKey}');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['candidates'][0]['content']['parts'][0]['text'].toString().trim();
    }
    return 'Erreur Gemini (${response.statusCode}) : vérifiez votre clé API.';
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
                Text('Module IA (Gemini)'),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(
                  Icons.key_rounded,
                  color: ApiConfig.geminiApiKey.isNotEmpty
                      ? AppTheme.statusActive
                      : null,
                ),
                tooltip: 'Configurer clé API Gemini',
                onPressed: _showApiKeyDialog,
              ),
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
                Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Assistant Gemini'),
                Tab(icon: Icon(Icons.analytics_outlined), text: 'Scoring Risque'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Onglet 1 : Vrai Chat IA Gemini
              Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    color: AppTheme.secondaryCyan.withOpacity(0.1),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Moteur : $_providerLabel',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.secondaryCyan,
                          ),
                        ),
                        InkWell(
                          onTap: _showApiKeyDialog,
                          child: Text(
                            ApiConfig.geminiApiKey.isNotEmpty
                                ? 'Clé configurée'
                                : 'Configurer clé API',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Row(
                      children: [
                        _quickChip('Compare les alternants et les initiaux'),
                        const SizedBox(width: 8),
                        _quickChip('Rédige un email d\'alerte pour les étudiants à risque'),
                        const SizedBox(width: 8),
                        _quickChip('Qui est le major et quel est son parcours ?'),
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
                            constraints: const BoxConstraints(maxWidth: 340),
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
                            child: SelectableText(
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
                                hintText: 'Demandez n\'importe quoi à Gemini...',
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

              // Onglet 2 : Scoring & Détection de décrochage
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
