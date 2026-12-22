import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../l10n/app_localizations.dart';
import '../services/ai_food_service.dart';

/// Collapsible "Fill with AI" card: the user writes a description and/or
/// attaches a photo, and [onResult] receives the estimate. It never saves
/// anything itself; the host screen only fills its form.
class AiPromptCard extends StatefulWidget {
  const AiPromptCard({
    super.key,
    required this.mode,
    required this.onResult,
    this.service,
  });

  final AiFoodMode mode;
  final ValueChanged<AiFoodEstimate> onResult;
  final AiFoodService? service;

  @override
  State<AiPromptCard> createState() => _AiPromptCardState();
}

class _AiPromptCardState extends State<AiPromptCard> {
  final _textCtrl = TextEditingController();
  final _picker = ImagePicker();
  bool _expanded = false;
  bool _loading = false;
  Uint8List? _imageBytes;
  String _imageMime = 'image/jpeg';

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
  }

  static String _mimeFor(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    if (p.endsWith('.heic')) return 'image/heic';
    if (p.endsWith('.heif')) return 'image/heif';
    return 'image/jpeg';
  }

  Future<void> _pick(ImageSource source) async {
    try {
      // Downscaled so uploads stay ~100-200 KB; plenty for food recognition.
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageMime = _mimeFor(file.path);
      });
    } catch (_) {
      if (mounted) _showSnack(_l10n.aiImagePickFailed);
    }
  }

  Future<void> _analyze() async {
    final l10n = _l10n;
    final text = _textCtrl.text.trim();
    if (text.isEmpty && _imageBytes == null) {
      _showSnack(l10n.aiPromptEmpty);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    final result = await (widget.service ?? AiFoodService()).analyze(
      text: text,
      imageBytes: _imageBytes,
      imageMime: _imageMime,
      locale: Localizations.localeOf(context).languageCode,
      now: DateTime.now(),
      mode: widget.mode,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case AiFoodFound(:final estimate):
        // Collapse so the filled form is visible; inputs are kept so the user
        // can tweak the prompt and run it again.
        setState(() => _expanded = false);
        widget.onResult(estimate);
      case AiNotFood():
        _showSnack(l10n.aiNotFood);
      case AiRateLimited():
        _showSnack(l10n.aiRateLimited);
      case AiServiceError():
        _showSnack(l10n.aiServiceError);
      case AiNetworkError():
        _showSnack(l10n.networkError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(Icons.auto_awesome, color: cs.primary),
              title: Text(l10n.aiFillTitle),
              subtitle: Text(l10n.aiFillSubtitle),
              trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
              onTap: _loading
                  ? null
                  : () => setState(() => _expanded = !_expanded),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _textCtrl,
                      enabled: !_loading,
                      minLines: 2,
                      maxLines: 5,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: _imageBytes != null
                            ? l10n.aiPromptHintWithImage
                            : l10n.aiPromptHint,
                        border: const OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_imageBytes != null) ...[
                      _ImagePreview(
                        bytes: _imageBytes!,
                        onRemove: _loading
                            ? null
                            : () => setState(() => _imageBytes = null),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _loading
                                ? null
                                : () => _pick(ImageSource.camera),
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.aiCamera),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _loading
                                ? null
                                : () => _pick(ImageSource.gallery),
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.aiGallery),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loading ? null : _analyze,
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome),
                      label: Text(_loading ? l10n.aiAnalyzing : l10n.aiAnalyze),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.bytes, required this.onRemove});

  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton.filledTonal(
            icon: const Icon(Icons.close, size: 18),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
