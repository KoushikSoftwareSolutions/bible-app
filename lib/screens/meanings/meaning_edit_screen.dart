import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../utils/meanings_service.dart';
import 'package:image_picker/image_picker.dart';

class MeaningEditScreen extends StatefulWidget {
  final String verseId;
  final String word;

  const MeaningEditScreen(
      {super.key, required this.verseId, required this.word});

  @override
  State<MeaningEditScreen> createState() => _MeaningEditScreenState();
}

class _MeaningEditScreenState extends State<MeaningEditScreen> {
  final MeaningsService _svc = Get.find<MeaningsService>();
  final TextEditingController _ctrl = TextEditingController();
  final List<Uint8List> _images = [];
  final ImagePicker _picker = ImagePicker();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final existing = _svc.getEntry(widget.verseId, widget.word);
    if (existing != null) {
      _ctrl.text = existing['meaning']?.toString() ?? '';
      final imgs = existing['images'];
      if (imgs is List) {
        for (final b64 in imgs) {
          try {
            final bytes =
                Uri.parse(b64).data?.contentAsBytes() ?? const <int>[];
            if (bytes.isNotEmpty) _images.add(Uint8List.fromList(bytes));
          } catch (_) {}
        }
      }
    }
  }

  Future<void> _pickImage() async {
    final XFile? file =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _images.add(bytes));
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      // Convert images to base64 data URIs for storage
      final encoded = _images
          .map((b) => 'data:image/png;base64,${base64Encode(b)}')
          .toList();
      await _svc.saveEntry(
          widget.verseId, widget.word, _ctrl.text.trim(), encoded);
      Get.back(result: true);
    } catch (e) {
      Get.snackbar('Error', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Meaning — ${widget.word}'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Get.toNamed('/settings'),
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        final hPad = isLandscape ? 24.0 : 16.0;
        final vPad = isLandscape ? 20.0 : 16.0;
        BoxDecoration neumoCard(BuildContext ctx) {
          final scheme = Theme.of(ctx).colorScheme;
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final base = scheme.surface;
          final shadowDark = isDark
              ? Colors.black.withOpacity(0.6)
              : Colors.black.withOpacity(0.08);
          final shadowLight = isDark
              ? Colors.white.withOpacity(0.06)
              : Colors.white.withOpacity(0.9);
          return BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: shadowDark,
                  offset: const Offset(2, 2),
                  blurRadius: 8,
                  spreadRadius: 0),
              BoxShadow(
                  color: shadowLight,
                  offset: const Offset(-2, -2),
                  blurRadius: 8,
                  spreadRadius: 0),
            ],
          );
        }

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit meaning for "${widget.word}"',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Container(
                decoration: neumoCard(context),
                padding: EdgeInsets.all(isLandscape ? 16 : 12),
                child: TextField(
                  controller: _ctrl,
                  minLines: isLandscape ? 4 : 3,
                  maxLines: isLandscape ? 8 : 5,
                  expands: false,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Write meaning (2-3 lines)...',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Images', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Container(
                decoration: neumoCard(context),
                padding: EdgeInsets.all(isLandscape ? 12 : 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _images.length; i++)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(_images[i],
                                width: 110, height: 110, fit: BoxFit.cover),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: GestureDetector(
                              onTap: () => setState(() => _images.removeAt(i)),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 16),
                              ),
                            ),
                          )
                        ],
                      ),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.photo),
                      label: const Text('Add image'),
                    ),
                  ],
                ),
              )
            ],
          ),
        );
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _loading ? null : _save,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Save'),
            ),
          ),
        ),
      ),
    );
  }
}
