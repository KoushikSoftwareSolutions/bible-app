import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/auth_service.dart';
import '../../services/word_meanings_service.dart';

class MeaningEditScreen extends StatefulWidget {
  final String? verseId;
  final String word;

  const MeaningEditScreen({
    super.key,
    this.verseId,
    required this.word,
  });

  @override
  State<MeaningEditScreen> createState() => _MeaningEditScreenState();
}

class _PendingUpload {
  final String id;
  final Uint8List bytes;
  double progress;
  final Completer<String> completer = Completer<String>();
  _PendingUpload({required this.id, required this.bytes, this.progress = 0.0});
}

class _MeaningEditScreenState extends State<MeaningEditScreen> {
  final AuthService _authService = Get.find<AuthService>();
  final WordMeaningsService _wordMeaningsService =
      Get.find<WordMeaningsService>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final TextEditingController _ctrl = TextEditingController();
  final List<_PendingUpload> _pendingUploads = [];
  final List<String> _existingImageUrls = [];
  final Set<String> _deletingUrls = {};
  final ImagePicker _picker = ImagePicker();
  bool _loading = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _isAdmin = _authService.isAdmin.value;

    // Check if user is admin, if not redirect to view screen
    if (!_isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.snackbar(
          'Access Denied',
          'Only admin users can edit meanings',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Get.theme.colorScheme.error,
          colorText: Get.theme.colorScheme.onError,
        );
        Get.back();
        Get.toNamed('/meanings/view', arguments: {'word': widget.word});
      });
      return;
    }

    _loadExistingMeaning();
  }

  Future<void> _loadExistingMeaning() async {
    try {
      setState(() => _loading = true);

      // Query the words collection for the specific word
      final querySnapshot = await _firestore
          .collection('words')
          .where('word', isEqualTo: widget.word)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final data = doc.data();

        _ctrl.text = data['meaning']?.toString() ?? '';
        _existingImageUrls.clear();
        _existingImageUrls.addAll(List<String>.from(data['imageUrls'] ?? []));
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to load existing meaning: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _pickImage() async {
    // allow selecting multiple images at once
    final List<XFile>? files = await _picker.pickMultiImage(imageQuality: 80);
    if (files == null || files.isEmpty) return;
    for (final file in files) {
      try {
        final bytes = await file.readAsBytes();
        final id = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
        final pu = _PendingUpload(id: id, bytes: bytes);
        setState(() => _pendingUploads.add(pu));
        // start uploading immediately for each picked image
        _startUploadForPending(pu);
      } catch (e) {
        Get.snackbar('Image Error', 'Failed to read image: ${e.toString()}');
      }
    }
  }

  void _startUploadForPending(_PendingUpload pu) async {
    try {
      final fileName =
          '${widget.word}_${DateTime.now().millisecondsSinceEpoch}_${pu.id}.jpg';
      final ref = _storage.ref().child('word_images/$fileName');
      final uploadTask = ref.putData(
        pu.bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final sub = uploadTask.snapshotEvents.listen((snapshot) {
        final total = snapshot.totalBytes;
        final transferred = snapshot.bytesTransferred;
        final prog = (total > 0) ? transferred / total : 0.0;
        setState(() {
          pu.progress = prog.clamp(0.0, 1.0);
        });
      });

      final snapshot = await uploadTask;
      await sub.cancel();
      final downloadUrl = await snapshot.ref.getDownloadURL();
      // complete the future so callers know
      if (!pu.completer.isCompleted) pu.completer.complete(downloadUrl);
      setState(() {
        // remove pending upload and add to existing urls
        _pendingUploads.removeWhere((p) => p.id == pu.id);
        _existingImageUrls.add(downloadUrl);
      });
    } catch (e) {
      if (!pu.completer.isCompleted) pu.completer.completeError(e);
      setState(() {
        _pendingUploads.removeWhere((p) => p.id == pu.id);
      });
      Get.snackbar('Upload failed', 'Failed to upload image: ${e.toString()}');
    }
  }

  Future<void> _removeExistingImageAt(int index) async {
    if (index < 0 || index >= _existingImageUrls.length) return;
    final url = _existingImageUrls[index];
    // mark as deleting to show per-image spinner
    setState(() {
      _deletingUrls.add(url);
      _loading = true;
    });
    try {
      // Attempt to delete from Firebase Storage
      final ref = _storage.refFromURL(url);
      await ref.delete();

      // If delete succeeds, remove locally
      setState(() {
        _existingImageUrls.removeAt(index);
        _deletingUrls.remove(url);
      });

      Get.snackbar(
        'Deleted',
        'Image removed from storage',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      // Deletion failed — inform the user but don't remove until confirmed
      setState(() {
        _deletingUrls.remove(url);
      });
      Get.snackbar(
        'Delete failed',
        'Could not remove image from storage: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  // Image uploads are started immediately on pick; pending uploads are tracked
  // in `_pendingUploads` and completed uploads are added to `_existingImageUrls`.

  Future<void> _save() async {
    if (!_isAdmin) {
      Get.snackbar(
        'Access Denied',
        'Only admin users can save meanings',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final meaning = _ctrl.text.trim();

      // Wait for any pending uploads started on pick to complete
      if (_pendingUploads.isNotEmpty) {
        try {
          final results =
              await Future.wait(_pendingUploads.map((p) => p.completer.future));
          for (var url in results) {
            if (!_existingImageUrls.contains(url)) _existingImageUrls.add(url);
          }
        } catch (e) {
          Get.snackbar(
            'Upload Error',
            'One or more image uploads failed: ${e.toString()}',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Get.theme.colorScheme.error,
            colorText: Get.theme.colorScheme.onError,
          );
          setState(() => _loading = false);
          return;
        }
      }

      // Final list of image URLs (existing includes newly uploaded images)
      final allImageUrls = List<String>.from(_existingImageUrls);

      // Prepare document data
      final wordData = {
        'word': widget.word,
        'meaning': meaning,
        'imageUrls': allImageUrls,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Check if document already exists
      final querySnapshot = await _firestore
          .collection('words')
          .where('word', isEqualTo: widget.word)
          .limit(1)
          .get();
      // debug: querySnapshot contents removed from logs

      if (querySnapshot.docs.isNotEmpty) {
        // Update existing document
        await querySnapshot.docs.first.reference.update(wordData);
      } else {
        // Create new document
        wordData['createdAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('words').add(wordData);
        // debug: wordData removed from logs
      }

      // Clear cache for this word to update highlighting
      await _wordMeaningsService.clearCacheForWord(widget.word);

      // Navigate back first, then show success message
      Get.back(result: true);

      // Show success message after navigation
      Future.delayed(const Duration(milliseconds: 100), () {
        Get.snackbar(
          'Success',
          'Meaning saved successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Get.theme.colorScheme.primary,
          colorText: Get.theme.colorScheme.onPrimary,
        );
      });
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save meaning: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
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
        // Settings removed temporarily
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
              ? Colors.black.withAlpha((0.6 * 255).round())
              : Colors.black.withAlpha((0.08 * 255).round());
          final shadowLight = isDark
              ? Colors.white.withAlpha((0.06 * 255).round())
              : Colors.white.withAlpha((0.9 * 255).round());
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
                    // Existing images from Firestore
                    for (var i = 0; i < _existingImageUrls.length; i++)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              _existingImageUrls[i],
                              width: 110,
                              height: 110,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  width: 110,
                                  height: 110,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 110,
                                  height: 110,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .errorContainer,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onErrorContainer,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Failed',
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onErrorContainer,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: _deletingUrls.contains(_existingImageUrls[i])
                                ? Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  )
                                : GestureDetector(
                                    onTap: () async {
                                      await _removeExistingImageAt(i);
                                    },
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
                    // Pending uploads (images picked & uploading)
                    for (var i = 0; i < _pendingUploads.length; i++)
                      Builder(builder: (context) {
                        final pu = _pendingUploads[i];
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(pu.bytes,
                                  width: 110, height: 110, fit: BoxFit.cover),
                            ),
                            Positioned(
                              right: 4,
                              top: 4,
                              child: (pu.progress > 0 && pu.progress < 1)
                                  ? Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      padding: const EdgeInsets.all(6),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                            value: pu.progress,
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                          Text(
                                            '${(pu.progress * 100).toStringAsFixed(0)}%',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    )
                                  : GestureDetector(
                                      onTap: () => setState(() {
                                        final removed =
                                            _pendingUploads.removeAt(i);
                                        if (!removed.completer.isCompleted) {
                                          removed.completer
                                              .completeError('cancelled');
                                        }
                                      }),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.all(2),
                                        child: const Icon(Icons.close,
                                            color: Colors.white, size: 16),
                                      ),
                                    ),
                            )
                          ],
                        );
                      }),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.photo),
                      label: const Text('Add images'),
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
              onPressed:
                  (_loading || _pendingUploads.isNotEmpty) ? null : _save,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : (_pendingUploads.isNotEmpty
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save)),
              label: const Text('Save'),
            ),
          ),
        ),
      ),
    );
  }
}
