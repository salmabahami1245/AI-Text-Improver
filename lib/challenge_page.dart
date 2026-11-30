
import 'package:flutter/material.dart';
import 'ai_service.dart';

class ChallengePage extends StatefulWidget {
  const ChallengePage({super.key});

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  // TODO 1 : paramètres du défi
  final TextEditingController _textController =
      TextEditingController();

  String _type = 'Correction et reformulation';
  String _style = 'Professionnel';

  // TODO 2 : résultat et chargement
  String _result = '';
  String _error = '';
  bool _isLoading = false;

  final Color _primaryColor = const Color(0xFF4F46E5);

  // TODO 3 : construction du prompt
  String _buildPrompt(String text) {
    return '''
Tu es un assistant spécialisé dans l'amélioration de textes.

Type d'amélioration : $_type
Style souhaité : $_style

Consignes :
- Respecte le type d'amélioration demandé.
- Conserve le sens original du texte.
- Conserve la langue du texte original.
- Respecte le style choisi lors de la reformulation.
- Retourne uniquement le texte amélioré.
- Ne donne aucune explication.

Texte à améliorer :
$text
''';
  }

  // TODO 4 : appel au service IA
  Future<void> _improveText() async {
    final text = _textController.text.trim();

    if (text.isEmpty) {
      setState(() {
        _error = 'Veuillez saisir un texte.';
        _result = '';
      });
      return;
    }

    final prompt = _buildPrompt(text);

    if (prompt.length > 2500) {
      setState(() {
        _error = 'Votre texte est trop long.';
        _result = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _result = '';
      _error = '';
    });

    try {
      final response = await AIService.generate(prompt);

      if (!mounted) return;

      setState(() {
        _result = response;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            'Impossible de générer le texte. '
            'Vérifiez que FastAPI et Ollama sont démarrés.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  // TODO 5 : interface et affichage du résultat
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FF),

      appBar: AppBar(
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'AI Text Improver',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                // En-tête
                Icon(
                  Icons.auto_awesome,
                  size: 48,
                  color: _primaryColor,
                ),

                const SizedBox(height: 12),

                const Text(
                  'Améliorez vos textes avec l’IA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF312E81),
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Corrigez et reformulez vos textes '
                  'en quelques secondes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 25),

                // Carte de saisie
                Card(
                  color: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: Padding(
                    padding: const EdgeInsets.all(24),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [

                        const Text(
                          'Votre texte',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Champ de saisie
                        TextField(
                          controller: _textController,
                          enabled: !_isLoading,
                          maxLines: 6,
                          maxLength: 1500,

                          decoration: InputDecoration(
                            hintText:
                                'Saisissez votre texte ici...',

                            filled: true,
                            fillColor: const Color(0xFFF8F9FC),

                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                          ),
                        ),

                        const SizedBox(height: 15),

                        // Paramètre 1
                        const Text(
                          'Type d’amélioration',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        DropdownButtonFormField<String>(
                          value: _type,
                          isExpanded: true,

                          decoration: InputDecoration(
                            prefixIcon:
                                const Icon(Icons.edit_note),

                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                          ),

                          items: const [
                            DropdownMenuItem(
                              value: 'Correction uniquement',
                              child: Text(
                                'Correction uniquement',
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Reformulation uniquement',
                              child: Text(
                                'Reformulation uniquement',
                              ),
                            ),
                            DropdownMenuItem(
                              value:
                                  'Correction et reformulation',
                              child: Text(
                                'Correction et reformulation',
                              ),
                            ),
                          ],

                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  setState(() {
                                    _type = value!;
                                  });
                                },
                        ),

                        const SizedBox(height: 20),

                        // Paramètre 2
                        const Text(
                          'Style du texte',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        DropdownButtonFormField<String>(
                          value: _style,
                          isExpanded: true,

                          decoration: InputDecoration(
                            prefixIcon:
                                const Icon(Icons.style_outlined),

                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                          ),

                          items: const [
                            DropdownMenuItem(
                              value: 'Professionnel',
                              child: Text('Professionnel'),
                            ),
                            DropdownMenuItem(
                              value: 'Simple',
                              child: Text('Simple'),
                            ),
                            DropdownMenuItem(
                              value: 'Académique',
                              child: Text('Académique'),
                            ),
                            DropdownMenuItem(
                              value: 'Amical',
                              child: Text('Amical'),
                            ),
                          ],

                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  setState(() {
                                    _style = value!;
                                  });
                                },
                        ),

                        const SizedBox(height: 25),

                        // Bouton de génération
                        SizedBox(
                          height: 52,

                          child: ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : _improveText,

                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryColor,
                              foregroundColor: Colors.white,

                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),

                            icon: const Icon(
                              Icons.auto_awesome,
                            ),

                            label: Text(
                              _isLoading
                                  ? 'Génération en cours...'
                                  : 'Améliorer mon texte',

                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Chargement
                if (_isLoading)
                  Column(
                    children: [
                      CircularProgressIndicator(
                        color: _primaryColor,
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'L’intelligence artificielle '
                        'améliore votre texte...',
                      ),
                    ],
                  ),

                // Gestion des erreurs
                if (_error.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),

                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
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

                // Affichage du résultat
                if (_result.isNotEmpty)
                  Card(
                    color: Colors.white,
                    elevation: 2,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: Padding(
                      padding: const EdgeInsets.all(24),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),

                              SizedBox(width: 10),

                              Text(
                                'Texte amélioré',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 15),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),

                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),

                            child: SelectableText(
                              _result,

                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.6,
                                color: Color(0xFF166534),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 25),

                const Text(
                  'Powered by Generative AI',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
