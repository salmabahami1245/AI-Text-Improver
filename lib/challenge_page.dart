
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ai_service.dart';

class ChallengePage extends StatefulWidget {
  const ChallengePage({super.key});

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  final TextEditingController _textController = TextEditingController();

  static const Color _primary = Color(0xFF6D28D9);

  String _type = 'Correction';
  String _style = 'Professionnel';
  String _length = 'Normale';
  String _language = 'Anglais';

  String _result = '';
  String _original = '';
  String _error = '';

  bool _isLoading = false;
  bool _darkMode = false;

  double _duration = 0;

  final List<Map<String, String>> _history = [];

  final Map<String, IconData> _operations = {
    'Correction': Icons.spellcheck,
    'Reformulation': Icons.auto_awesome,
    'Résumé': Icons.short_text,
    'Développement': Icons.notes,
    'Traduction': Icons.translate,
  };

  Color get _background => _darkMode
      ? const Color(0xFF111827)
      : const Color(0xFFF5F3FF);

  Color get _surface => _darkMode
      ? const Color(0xFF1F2937)
      : Colors.white;

  Color get _textColor => _darkMode
      ? Colors.white
      : const Color(0xFF1E1B4B);

  Color get _secondary => _darkMode
      ? const Color(0xFFCBD5E1)
      : const Color(0xFF64748B);

  Color get _border => _darkMode
      ? const Color(0xFF374151)
      : const Color(0xFFE5E7EB);

  int _wordCount(String text) {
    if (text.trim().isEmpty) return 0;
    return text.trim().split(RegExp(r'\s+')).length;
  }

  String _buildPrompt(String text) {
    String instruction;

    switch (_type) {
      case 'Correction':
        instruction = '''
Corrige uniquement les fautes d'orthographe,
de grammaire et de ponctuation.
Ne reformule pas les phrases.
Ne remplace pas les mots corrects par des synonymes.
Conserve le sens, le style et la langue originale.
''';
        break;

      case 'Reformulation':
        instruction = '''
Reformule le texte dans un style $_style.
Longueur souhaitée : $_length.
Améliore la clarté et la fluidité.
Corrige les fautes éventuelles.
Conserve le sens et la langue originale.
''';
        break;

      case 'Résumé':
        instruction = '''
Résume le texte en conservant les informations essentielles.
Longueur souhaitée : $_length.
Conserve la langue originale.
N'ajoute aucune nouvelle information.
''';
        break;

      case 'Développement':
        instruction = '''
Développe légèrement le texte.
Style souhaité : $_style.
Longueur souhaitée : $_length.
Améliore les explications sans inventer de faits.
Conserve la langue originale.
Reste concis.
''';
        break;

      case 'Traduction':
        instruction = '''
Traduis fidèlement le texte en $_language.
Respecte le sens et le ton original.
''';
        break;

      default:
        instruction = 'Améliore le texte.';
    }

    return '''
Tu es un assistant professionnel de rédaction.

$instruction

Retourne uniquement le texte final.
Ne donne ni titre supplémentaire, ni commentaire,
ni explication, ni guillemets inutiles.
Limite la réponse à environ 80 mots si possible,
sans supprimer les informations nécessaires.

TEXTE SOURCE :
$text
''';
  }

  Future<void> _generate() async {
    if (_isLoading) return;

    final text = _textController.text.trim();

    if (text.isEmpty) {
      setState(() {
        _error = 'Veuillez saisir un texte.';
      });
      return;
    }

    final prompt = _buildPrompt(text);

    if (prompt.length > 2500) {
      setState(() {
        _error = 'Le texte est trop long.';
      });
      return;
    }

    FocusScope.of(context).unfocus();

    final operation = _type;
    final stopwatch = Stopwatch()..start();

    setState(() {
      _isLoading = true;
      _error = '';
      _result = '';
      _original = text;
      _duration = 0;
    });

    try {
      final response = await AIService.generate(prompt);

      stopwatch.stop();

      if (!mounted) return;

      if (response.trim().isEmpty) {
        throw Exception('Réponse vide');
      }

      setState(() {
        _result = response.trim();
        _duration = stopwatch.elapsedMilliseconds / 1000;

        _history.insert(0, {
          'type': operation,
          'original': text,
          'result': _result,
          'duration': _duration.toStringAsFixed(2),
        });

        if (_history.length > 20) {
          _history.removeLast();
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            'La génération a échoué. Vérifiez que FastAPI '
            'et Ollama sont démarrés, puis réessayez.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _copyResult() async {
    if (_result.isEmpty) return;

    await Clipboard.setData(
      ClipboardData(text: _result),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Texte copié avec succès !'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _clear() {
    setState(() {
      _textController.clear();
      _result = '';
      _original = '';
      _error = '';
      _duration = 0;
    });
  }

  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.65,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.history, color: _textColor),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Historique',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Effacer l’historique',
                            onPressed: _history.isEmpty
                                ? null
                                : () {
                                    setState(() {
                                      _history.clear();
                                    });
                                    updateSheet(() {});
                                  },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: _history.isEmpty
                            ? Center(
                                child: Text(
                                  'Aucune génération pour le moment.',
                                  style: TextStyle(color: _secondary),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _history.length,
                                separatorBuilder: (_, __) =>
                                    Divider(color: _border),
                                itemBuilder: (context, index) {
                                  final item = _history[index];

                                  return ListTile(
                                    leading: const Icon(
                                      Icons.description_outlined,
                                      color: _primary,
                                    ),
                                    title: Text(
                                      item['type']!,
                                      style: TextStyle(
                                        color: _textColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      item['result']!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: _secondary,
                                      ),
                                    ),
                                    trailing: Icon(
                                      Icons.chevron_right,
                                      color: _secondary,
                                    ),
                                    onTap: () {
                                      setState(() {
                                        _type = item['type']!;
                                        _textController.text =
                                            item['original']!;
                                        _original = item['original']!;
                                        _result = item['result']!;
                                        _duration = double.tryParse(
                                              item['duration']!,
                                            ) ??
                                            0;
                                        _error = '';
                                      });

                                      Navigator.pop(sheetContext);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _heading(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _primary, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _textColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    required IconData icon,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      dropdownColor: _surface,
      style: TextStyle(color: _textColor, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: _secondary),
        prefixIcon: Icon(icon, color: _primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: _isLoading
          ? null
          : (value) {
              if (value != null) onChanged(value);
            },
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF4C1D95),
            Color(0xFF7C3AED),
            Color(0xFF9333EA),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome,
            color: Colors.white,
            size: 34,
          ),
          SizedBox(height: 14),
          Text(
            'Votre assistant de rédaction IA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Transformez vos idées en textes clairs, '
            'fluides et professionnels.',
            style: TextStyle(
              color: Color(0xFFEDE9FE),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          SizedBox(height: 18),
          Text(
            'IA locale • Qwen 2.5 • Ollama',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _operationSelector() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Choisir une opération', Icons.tune),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _operations.entries.map((entry) {
              final selected = _type == entry.key;

              return ChoiceChip(
                avatar: Icon(
                  entry.value,
                  size: 18,
                  color: selected ? Colors.white : _primary,
                ),
                label: Text(entry.key),
                selected: selected,
                showCheckmark: false,
                selectedColor: _primary,
                backgroundColor: _surface,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : _textColor,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(
                  color: selected ? _primary : _border,
                ),
                onSelected: _isLoading
                    ? null
                    : (_) {
                        setState(() {
                          _type = entry.key;
                          _error = '';
                        });
                      },
              );
            }).toList(),
          ),

          if (_type == 'Reformulation' ||
              _type == 'Développement') ...[
            const SizedBox(height: 20),
            _dropdown(
              label: 'Ton du texte',
              value: _style,
              items: const [
                'Professionnel',
                'Académique',
                'Simple',
                'Amical',
                'Persuasif',
                'Formel',
              ],
              icon: Icons.style_outlined,
              onChanged: (value) {
                setState(() => _style = value);
              },
            ),
          ],

          if (_type == 'Reformulation' ||
              _type == 'Résumé' ||
              _type == 'Développement') ...[
            const SizedBox(height: 16),
            _dropdown(
              label: 'Longueur souhaitée',
              value: _length,
              items: const [
                'Courte',
                'Normale',
                'Détaillée',
              ],
              icon: Icons.format_align_left,
              onChanged: (value) {
                setState(() => _length = value);
              },
            ),
          ],

          if (_type == 'Traduction') ...[
            const SizedBox(height: 20),
            _dropdown(
              label: 'Langue de destination',
              value: _language,
              items: const [
                'Français',
                'Anglais',
                'Arabe',
                'Espagnol',
                'Allemand',
              ],
              icon: Icons.language,
              onChanged: (value) {
                setState(() => _language = value);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _editor() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Votre texte',
                  Icons.edit_note,
                ),
              ),
              IconButton(
                tooltip: 'Effacer',
                onPressed: _isLoading ? null : _clear,
                icon: Icon(
                  Icons.delete_outline,
                  color: _secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _textController,
            enabled: !_isLoading,
            minLines: 7,
            maxLines: 12,
            maxLength: 1500,
            style: TextStyle(
              color: _textColor,
              height: 1.6,
              fontSize: 15,
            ),
            onChanged: (_) {
              setState(() {
                _error = '';
              });
            },
            decoration: InputDecoration(
              hintText: 'Saisissez ou collez votre texte ici...',
              hintStyle: TextStyle(color: _secondary),
              filled: true,
              fillColor: _background,
              counterStyle: TextStyle(color: _secondary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _border),
              ),
            ),
          ),
          Text(
            '${_wordCount(_textController.text)} mots'
            ' • ${_textController.text.length} caractères',
            style: TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _generate,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                _isLoading
                    ? 'Génération en cours...'
                    : 'Générer avec l’IA',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _output() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Résultat généré',
                  Icons.auto_awesome,
                ),
              ),
              IconButton(
                tooltip: 'Copier le résultat',
                onPressed: _result.isEmpty ? null : _copyResult,
                icon: Icon(
                  Icons.copy_outlined,
                  color: _result.isEmpty ? _secondary : _primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_isLoading) ...[
            const LinearProgressIndicator(color: _primary),
            const SizedBox(height: 25),
            Text(
              'L’intelligence artificielle traite votre texte...',
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondary),
            ),
          ] else if (_result.isEmpty) ...[
            const SizedBox(height: 45),
            Icon(
              Icons.article_outlined,
              size: 54,
              color: _secondary,
            ),
            const SizedBox(height: 15),
            Text(
              'Votre résultat apparaîtra ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondary),
            ),
            const SizedBox(height: 45),
          ] else ...[
            Container(
              constraints: const BoxConstraints(minHeight: 180),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: SelectableText(
                _result,
                style: TextStyle(
                  color: _textColor,
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _stat(
                  Icons.text_fields,
                  '${_wordCount(_result)} mots',
                ),
                _stat(
                  Icons.timer_outlined,
                  '${_duration.toStringAsFixed(2)} s',
                ),
                _stat(
                  Icons.check_circle_outline,
                  'Terminé',
                ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _copyResult,
              icon: const Icon(Icons.copy),
              label: const Text('Copier le résultat'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _textController.text = _result;
                  _result = '';
                  _original = '';
                  _duration = 0;
                  _error = '';
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Réutiliser ce texte'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: _textColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparison() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('Comparaison avant / après', Icons.compare_arrows),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final before = _comparisonText(
                'Texte original',
                _original,
                Colors.orange,
              );

              final after = _comparisonText(
                'Texte généré',
                _result,
                Colors.green,
              );

              if (constraints.maxWidth >= 650) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: before),
                    const SizedBox(width: 16),
                    Expanded(child: after),
                  ],
                );
              }

              return Column(
                children: [
                  before,
                  const SizedBox(height: 16),
                  after,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _comparisonText(
    String title,
    String text,
    Color color,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          SelectableText(
            text,
            style: TextStyle(
              color: _textColor,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${_wordCount(text)} mots',
            style: TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness:
            _darkMode ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _primary,
          brightness:
              _darkMode ? Brightness.dark : Brightness.light,
        ),
      ),
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _surface,
          foregroundColor: _textColor,
          elevation: 0,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  'AI Text Improver',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Historique',
              onPressed: _isLoading ? null : _showHistory,
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: 'Changer le thème',
              onPressed: () {
                setState(() {
                  _darkMode = !_darkMode;
                });
              },
              icon: Icon(
                _darkMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1200,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _hero(),
                  const SizedBox(height: 22),
                  _operationSelector(),
                  const SizedBox(height: 22),

                  if (_error.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error,
                              style: const TextStyle(
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 850) {
                        return Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _editor()),
                            const SizedBox(width: 20),
                            Expanded(child: _output()),
                          ],
                        );
                      }

                      return Column(
                        children: [
                          _editor(),
                          const SizedBox(height: 20),
                          _output(),
                        ],
                      );
                    },
                  ),

                  if (_result.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    _comparison(),
                  ],

                  const SizedBox(height: 30),
                  Text(
                    'AI Text Improver • GenAI Challenge 2026',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Salma Bahami & Manar Zouheir',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
