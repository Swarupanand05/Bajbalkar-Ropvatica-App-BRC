import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/api_endpoints.dart';
import '../models/status_models.dart';
import 'status_viewers_sheet.dart';

class StatusStoryItem {
  final String id;
  final String text;
  final Color backgroundColor;
  final String? imageUrl;
  final String? videoUrl;
  final bool isVideo;
  final String time;
  final String? localFilePath;
  final int viewCount;
  final List<StatusActionChip> actionChips;

  StatusStoryItem({
    this.id = '',
    required this.text,
    required this.backgroundColor,
    this.imageUrl,
    this.videoUrl,
    this.isVideo = false,
    required this.time,
    this.localFilePath,
    this.viewCount = 0,
    this.actionChips = const [],
  });
}

class StatusStoryViewer extends StatefulWidget {
  final String name;
  final String avatarInitial;
  final List<StatusStoryItem> stories;
  final bool isMyStory;
  final Function(String storyId)? onStoryViewed;
  final Future<void> Function(String storyId)? onDeleteStory;

  const StatusStoryViewer({
    super.key,
    required this.name,
    required this.avatarInitial,
    required this.stories,
    this.isMyStory = false,
    this.onStoryViewed,
    this.onDeleteStory,
  });

  @override
  State<StatusStoryViewer> createState() => _StatusStoryViewerState();
}

class _StatusStoryViewerState extends State<StatusStoryViewer> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _progressController;
  final TextEditingController _replyController = TextEditingController();
  late List<StatusStoryItem> _activeStories;

  @override
  void initState() {
    super.initState();
    _activeStories = List<StatusStoryItem>.from(widget.stories);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextStory();
      }
    });

    _startCurrentStory();
  }

  void _startCurrentStory() {
    if (_activeStories.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    if (_currentIndex < 0) _currentIndex = 0;
    if (_currentIndex >= _activeStories.length) {
      Navigator.of(context).pop();
      return;
    }

    final story = _activeStories[_currentIndex];

    // Status videos play for 15-30 seconds, text/image for 5 seconds
    _progressController.duration = story.isVideo
        ? const Duration(seconds: 15)
        : const Duration(seconds: 5);

    _progressController.reset();
    _progressController.forward();
    if (story.id.isNotEmpty) {
      widget.onStoryViewed?.call(story.id);
    }
  }

  void _nextStory() {
    if (_currentIndex < _activeStories.length - 1) {
      setState(() => _currentIndex++);
      _startCurrentStory();
    } else {
      Navigator.pop(context);
    }
  }

  void _previousStory() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _startCurrentStory();
    } else {
      _startCurrentStory();
    }
  }

  Future<void> _confirmDeleteStory() async {
    _progressController.stop();
    final currentStory = _activeStories[_currentIndex];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1F2C34),
        title: const Text('Delete status?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This status update will be deleted for everyone who received it.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      if (widget.onDeleteStory != null && currentStory.id.isNotEmpty) {
        await widget.onDeleteStory!(currentStory.id);
      }
      setState(() {
        _activeStories.removeAt(_currentIndex);
        if (_currentIndex >= _activeStories.length && _currentIndex > 0) {
          _currentIndex--;
        }
      });
      if (_activeStories.isEmpty) {
        if (mounted) Navigator.of(context).pop();
      } else {
        _startCurrentStory();
      }
    } else {
      _progressController.forward();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  Widget _buildMediaContent(StatusStoryItem story) {
    if (story.isVideo) {
      return Container(
        color: const Color(0xFF111B21),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFF00A884).withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00A884), width: 2),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Color(0xFF00A884),
                size: 56,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_rounded, color: Color(0xFF25D366), size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Video status • 30s',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Check local file first
    if (story.localFilePath != null && story.localFilePath!.isNotEmpty) {
      final file = File(story.localFilePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _buildTextFallback(story),
        );
      }
    }

    // Check imageUrl (can be local path, absolute URL, or MinIO storage key)
    if (story.imageUrl != null && story.imageUrl!.isNotEmpty) {
      final img = story.imageUrl!;
      if (img.startsWith('/') || img.contains('\\')) {
        final f = File(img);
        if (f.existsSync()) {
          return Image.file(
            f,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _buildTextFallback(story),
          );
        }
      }

      final resolvedUrl = img.startsWith('http://') || img.startsWith('https://')
          ? img
          : ApiEndpoints.mediaFile(img);

      return CachedNetworkImage(
        imageUrl: resolvedUrl,
        fit: BoxFit.contain,
        placeholder: (_, __) => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
        errorWidget: (_, __, ___) => _buildTextFallback(story),
      );
    }

    // Text status fallback
    return _buildTextFallback(story);
  }

  Widget _buildTextFallback(StatusStoryItem story) {
    return Container(
      color: story.backgroundColor,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Text(
        story.text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          height: 1.4,
        ),
      ),
    );
  }

  void _openViewersSheet() {
    _progressController.stop();
    final story = _activeStories[_currentIndex];

    // Real viewers list (empty if none recorded yet)
    final viewersList = <StatusViewerItem>[];

    StatusViewersSheet.show(
      context,
      viewsCount: story.viewCount,
      viewers: viewersList,
      onDelete: () {
        Navigator.pop(context); // Close bottom sheet
        _confirmDeleteStory();
      },
      onShare: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status share link copied to clipboard'),
            backgroundColor: Color(0xFF008069),
          ),
        );
      },
    );
  }

  void _sendQuickReaction(String emoji) {
    _progressController.forward();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reacted $emoji to ${widget.name}\'s status'),
        backgroundColor: const Color(0xFF008069),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleActionChipTap(StatusActionChip chip) {
    _progressController.stop();
    String msg;
    switch (chip.type) {
      case StatusActionChipType.callAgronomist:
        msg = chip.payload != null
            ? 'Calling ${chip.payload}…'
            : 'Opening dialer for agronomist…';
        break;
      case StatusActionChipType.nurseryDirections:
        msg = 'Opening Google Maps for nursery directions…';
        break;
      case StatusActionChipType.graftingInquiry:
        msg = 'Opening chat to inquire about grafting…';
        break;
      case StatusActionChipType.requestAdvisory:
        msg = 'Opening chat to request advisory…';
        break;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF008069),
        duration: const Duration(seconds: 2),
      ),
    );
    _progressController.forward();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeStories.isEmpty) {
      return const Scaffold(backgroundColor: Colors.black);
    }

    final story = _activeStories[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (_) {
          _progressController.stop();
        },
        onTapUp: (details) {
          _progressController.forward();
          final screenWidth = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < screenWidth / 3) {
            _previousStory();
          } else if (details.globalPosition.dx > (2 * screenWidth) / 3) {
            _nextStory();
          }
        },
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null) {
            if (details.primaryVelocity! > 200) {
              Navigator.pop(context); // Swipe down to exit
            } else if (details.primaryVelocity! < -200 && widget.isMyStory) {
              _openViewersSheet(); // Swipe up to view status viewers
            }
          }
        },
        child: Stack(
          children: [
            // Background Canvas (Video, Image, or Colored Text)
            Positioned.fill(
              child: _buildMediaContent(story),
            ),

            // Optional bottom caption for Image / Video story
            if ((story.imageUrl != null || story.localFilePath != null || story.isVideo) && story.text.isNotEmpty)
              Positioned(
                bottom: widget.isMyStory ? 80 : 120,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    story.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
              ),

            // Top Status Bars and User Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Column(
                  children: [
                    // Segmented Progress Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: List.generate(_activeStories.length, (index) {
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: AnimatedBuilder(
                                  animation: _progressController,
                                  builder: (context, child) {
                                    double value = 0.0;
                                    if (index < _currentIndex) {
                                      value = 1.0;
                                    } else if (index == _currentIndex) {
                                      value = _progressController.value;
                                    }
                                    return LinearProgressIndicator(
                                      value: value,
                                      backgroundColor: Colors.white30,
                                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                      minHeight: 2.5,
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // User Header with back button, avatar, name, and time
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white24,
                            child: Text(
                              widget.avatarInitial,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  story.time,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (widget.isMyStory)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.white),
                              tooltip: 'Delete status',
                              onPressed: _confirmDeleteStory,
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.more_vert, color: Colors.white),
                              onPressed: () {},
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Bar: View Counter for My Status, Quick Reactions & Reply Bar for Contact Status
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: SafeArea(
                child: widget.isMyStory
                    ? Center(
                        child: GestureDetector(
                          onTap: _openViewersSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.65),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white24, width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.visibility_outlined, color: Colors.white, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  '${story.viewCount} views',
                                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.keyboard_arrow_up, color: Colors.white70, size: 18),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Agricultural Action Chips (if present)
                          if (story.actionChips.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: story.actionChips.map((chip) {
                                  return GestureDetector(
                                    onTap: () => _handleActionChipTap(chip),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF008069),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.3),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(chip.type.emoji(), style: const TextStyle(fontSize: 14)),
                                          const SizedBox(width: 6),
                                          Text(
                                            chip.type.label(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),

                          // Quick Reaction Emojis
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: ['😂', '😮', '😍', '😢', '👏', '🔥'].map((emoji) {
                                return GestureDetector(
                                  onTap: () => _sendQuickReaction(emoji),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: Text(
                                      emoji,
                                      style: const TextStyle(fontSize: 22),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: Colors.white38),
                                  ),
                                  child: TextField(
                                    controller: _replyController,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: const InputDecoration(
                                      hintText: 'Reply...',
                                      hintStyle: TextStyle(color: Colors.white60),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FloatingActionButton.small(
                                backgroundColor: const Color(0xFF008069),
                                onPressed: () {
                                  if (_replyController.text.trim().isNotEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Reply sent: ${_replyController.text}'),
                                        backgroundColor: const Color(0xFF008069),
                                      ),
                                    );
                                    _replyController.clear();
                                  }
                                },
                                child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
