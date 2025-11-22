import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';
import '../../services/word_meanings_service.dart';

class MeaningViewScreen extends StatefulWidget {
  final String word;

  const MeaningViewScreen({super.key, required this.word});

  @override
  State<MeaningViewScreen> createState() => _MeaningViewScreenState();
}

class _MeaningViewScreenState extends State<MeaningViewScreen> {
  final AuthService _authService = Get.find<AuthService>();
  final WordMeaningsService _wordMeaningsService =
      Get.find<WordMeaningsService>();

  bool _loading = true;
  String? _meaning;
  List<String> _imageUrls = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMeaning();
  }

  Future<void> _loadMeaning() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      // Wait for WordMeaningsService to be ready
      if (!_wordMeaningsService.isReady) {
        await _wordMeaningsService.waitForInitialization();
      }

      // Get meaning and images from cache
      final meaning = await _wordMeaningsService.getMeaning(widget.word);
      final imageUrls = await _wordMeaningsService.getImageUrls(widget.word);

      setState(() {
        _meaning = meaning;
        _imageUrls = imageUrls;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load meaning: ${e.toString()}';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Widget _buildImageGrid() {
    if (_imageUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          'Images',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: _imageUrls.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () {
                // Open fullscreen viewer with hero transition
                Get.to(() => FullScreenImageViewer(
                      imageUrl: _imageUrls[index],
                      tag: _imageUrls[index],
                    ));
              },
              child: Hero(
                tag: _imageUrls[index],
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _imageUrls[index],
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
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
                        color: Theme.of(context).colorScheme.errorContainer,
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
                              'Failed to load',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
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
          // Show edit button only for admin users
          if (_authService.isAdmin.value)
            IconButton(
              tooltip: 'Edit Meaning',
              icon: const Icon(Icons.edit),
              onPressed: () {
                Get.toNamed('/meanings/edit', arguments: {
                  'word': widget.word,
                });
              },
            ),
          // Settings removed temporarily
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

        if (_loading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (_error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loadMeaning,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Meaning for "${widget.word}"',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              if (_meaning != null && _meaning!.isNotEmpty) ...[
                Container(
                  decoration: neumoCard(context),
                  padding: EdgeInsets.all(isLandscape ? 20 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Definition',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _meaning!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  decoration: neumoCard(context),
                  padding: EdgeInsets.all(isLandscape ? 20 : 16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 48,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No meaning available',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'The meaning for "${widget.word}" has not been added yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
              _buildImageGrid(),
            ],
          ),
        );
      }),
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final String tag;

  const FullScreenImageViewer(
      {super.key, required this.imageUrl, required this.tag});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Get.back(),
          )
        ],
      ),
      body: Center(
        child: Hero(
          tag: tag,
          child: InteractiveViewer(
            panEnabled: true,
            scaleEnabled: true,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Text(
                    'Failed to load image',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
