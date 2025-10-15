import 'dart:typed_data';

import 'package:flutter/material.dart';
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

class _MeaningEditScreenState extends State<MeaningEditScreen> {
  final AuthService _authService = Get.find<AuthService>();
  final WordMeaningsService _wordMeaningsService = Get.find<WordMeaningsService>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final TextEditingController _ctrl = TextEditingController();
  final List<Uint8List> _images = [];
  final List<String> _existingImageUrls = [];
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
    final XFile? file =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _images.add(bytes));
  }

  Future<List<String>> _uploadImages() async {
    final List<String> uploadedUrls = [];
    
    for (int i = 0; i < _images.length; i++) {
      try {
        final imageBytes = _images[i];
        final fileName = '${widget.word}_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        final ref = _storage.ref().child('word_images/$fileName');
        
        final uploadTask = ref.putData(
          imageBytes,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        
        final snapshot = await uploadTask;
        final downloadUrl = await snapshot.ref.getDownloadURL();
        uploadedUrls.add(downloadUrl);
      } catch (e) {
        throw 'Failed to upload image ${i + 1}: ${e.toString()}';
      }
    }
    
    return uploadedUrls;
  }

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
      
      // Upload new images to Firebase Storage
      final newImageUrls = await _uploadImages();
      
      // Combine existing and new image URLs
      final allImageUrls = [..._existingImageUrls, ...newImageUrls];
      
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
          debugPrint('querySnapshot: ${querySnapshot.docs}');

      if (querySnapshot.docs.isNotEmpty) {
        // Update existing document
        await querySnapshot.docs.first.reference.update(wordData);
      } else {
        // Create new document
        wordData['createdAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('words').add(wordData);
        debugPrint('wordData: $wordData');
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
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  width: 110,
                                  height: 110,
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 110,
                                  height: 110,
                                  color: Theme.of(context).colorScheme.errorContainer,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: Theme.of(context).colorScheme.onErrorContainer,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Failed',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.onErrorContainer,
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
                            child: GestureDetector(
                              onTap: () => setState(() => _existingImageUrls.removeAt(i)),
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
                    // New images to be uploaded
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
