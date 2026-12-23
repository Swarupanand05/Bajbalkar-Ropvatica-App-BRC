import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../channels/screens/channels_feed_screen.dart';
import '../../channels/screens/channel_view_screen.dart';
import '../../channels/state/channel_notifier.dart';
import '../../auth/state/auth_notifier.dart';
import '../../profile/screens/settings_screen.dart';
import '../../profile/screens/privacy_settings_screen.dart';
import '../models/status_models.dart';
import '../state/status_notifier.dart';
import '../widgets/status_story_viewer.dart';
import '../widgets/create_status_screen.dart';
import '../widgets/status_camera_preview_screen.dart';
import '../widgets/status_video_preview_screen.dart';
import '../../../core/services/chat_media_service.dart';

class UpdatesScreen extends StatefulWidget {
  const UpdatesScreen({super.key});

  @override
  State<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends State<UpdatesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<ChannelNotifier>().fetchPublicChannels();
        context.read<StatusNotifier>().fetchFeed();
      }
    });
  }

  String _formatRelativeTime(DateTime dateTime, bool isMr) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) {
      return isMr ? 'आत्ताच' : 'Just now';
    } else if (diff.inMinutes < 60) {
      return isMr ? '${diff.inMinutes} मि. पूर्वी' : '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return isMr ? '${diff.inHours} ता. पूर्वी' : '${diff.inHours}h ago';
    } else {
      return DateFormat('hh:mm a').format(dateTime);
    }
  }

  void _openMyStatusViewer(String userName) {
    final statusNotifier = context.read<StatusNotifier>();
    final myGroup = statusNotifier.myStatusGroup;

    if (myGroup != null && myGroup.activeStories.isNotEmpty) {
      final stories = myGroup.activeStories.map((s) {
        return StatusStoryItem(
          id: s.id,
          text: s.displayText,
          backgroundColor: s.backgroundColor,
          imageUrl: s.isVideo ? null : (s.localFilePath ?? s.mediaUrl),
          videoUrl: s.isVideo ? (s.localFilePath ?? s.mediaUrl) : null,
          isVideo: s.isVideo,
          time: s.formattedTime,
          localFilePath: s.localFilePath,
          viewCount: s.viewCount,
        );
      }).toList();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StatusStoryViewer(
            name: userName,
            avatarInitial: userName.isNotEmpty ? userName[0].toUpperCase() : 'M',
            stories: stories,
            isMyStory: true,
            onDeleteStory: (storyId) async {
              await statusNotifier.deleteStory(storyId);
            },
          ),
        ),
      );
    } else {
      _showAddStatusOptions();
    }
  }

  Future<void> _publishMediaStatus(
    File file,
    String caption, {
    bool isVideo = false,
    StatusPrivacy privacy = StatusPrivacy.myContacts,
    List<String> privacyExcludeIds = const [],
    List<String> privacyIncludeIds = const [],
    List<StatusActionChip> actionChips = const [],
  }) async {
    final statusNotifier = context.read<StatusNotifier>();
    final lang = context.read<AuthNotifier>().currentLanguage;
    final isMr = lang == 'mr';

    try {
      await statusNotifier.publishMediaStatus(
        file, caption,
        isVideo: isVideo,
        privacy: privacy,
        privacyExcludeIds: privacyExcludeIds,
        privacyIncludeIds: privacyIncludeIds,
        actionChips: actionChips,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr
                ? (isVideo ? 'व्हिडिओ स्टेटस जोडला गेला!' : 'फोटो स्टेटस जोडला गेला!')
                : (isVideo ? 'Video status posted!' : 'Photo status posted!')),
            backgroundColor: const Color(0xFF008069),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'स्टेटस जोडताना त्रुटी आली' : 'Failed to post status'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _publishTextStatus(
    String text,
    Color color, {
    StatusPrivacy privacy = StatusPrivacy.myContacts,
    List<String> privacyExcludeIds = const [],
    List<String> privacyIncludeIds = const [],
    List<StatusActionChip> actionChips = const [],
  }) async {
    final statusNotifier = context.read<StatusNotifier>();
    final lang = context.read<AuthNotifier>().currentLanguage;
    final isMr = lang == 'mr';

    try {
      await statusNotifier.publishTextStatus(
        text, color,
        privacy: privacy,
        privacyExcludeIds: privacyExcludeIds,
        privacyIncludeIds: privacyIncludeIds,
        actionChips: actionChips,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'मजकूर स्टेटस जोडला गेला!' : 'Status updated!'),
            backgroundColor: const Color(0xFF008069),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'स्टेटस जोडताना त्रुटी आली' : 'Failed to post status'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showAddStatusOptions([String? language]) {
    final lang = language ?? context.read<AuthNotifier>().currentLanguage;
    final isMr = lang == 'mr';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isMr ? 'नवीन स्टेटस जोडा' : 'Add to status',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF008069),
                  child: Icon(Icons.camera_alt_rounded, color: Colors.white),
                ),
                title: Text(isMr ? '📸 कॅमेरा फोटो' : '📸 Camera Photo'),
                subtitle: Text(isMr ? 'शेतातील किंवा पिकाचा थेट फोटो काढून स्टेटस ठेवा' : 'Take a photo of your crop or field'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final photo = await ChatMediaService().pickFromCamera();
                  if (!mounted) return;
                  if (photo != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StatusCameraPreviewScreen(
                          imageFile: photo,
                          onSendStatus: (caption, privacy, excludeIds, includeIds, chips) {
                            _publishMediaStatus(
                              photo, caption,
                              privacy: privacy,
                              privacyExcludeIds: excludeIds,
                              privacyIncludeIds: includeIds,
                              actionChips: chips,
                            );
                          },
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFD97706),
                  child: Icon(Icons.videocam_rounded, color: Colors.white),
                ),
                title: Text(isMr ? '🎥 व्हिडिओ रेकॉर्ड करा (३० से.)' : '🎥 Record Video (30s)'),
                subtitle: Text(isMr ? 'थेट ३० सेकंदांचा व्हिडिओ रेकॉर्ड करून स्टेटस ठेवा' : 'Record up to 30 seconds video for status'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final video = await ChatMediaService().recordVideoFromCamera(maxDuration: const Duration(seconds: 30));
                  if (!mounted) return;
                  if (video != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StatusVideoPreviewScreen(
                          videoFile: video,
                          onSendStatus: (caption, isMuted, privacy, excludeIds, includeIds, chips) {
                            _publishMediaStatus(
                              video,
                              caption,
                              isVideo: true,
                              privacy: privacy,
                              privacyExcludeIds: excludeIds,
                              privacyIncludeIds: includeIds,
                              actionChips: chips,
                            );
                          },
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF8E24AA),
                  child: Icon(Icons.edit_rounded, color: Colors.white),
                ),
                title: Text(isMr ? '✏️ मजकूर एडिटर' : '✏️ Text Editor'),
                subtitle: Text(isMr ? 'रंगीबेरंगी बॅकग्राउंडवर कृषी संदेश लिहा' : 'Write an update on a colorful background'),
                onTap: () {
                  Navigator.pop(ctx);
                  _createNewTextStatus();
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF1E88E5),
                  child: Icon(Icons.perm_media_rounded, color: Colors.white),
                ),
                title: Text(isMr ? '🖼️ गॅलरीतून फोटो किंवा व्हिडिओ निवडा' : '🖼️ Choose photo or video from gallery'),
                subtitle: Text(isMr ? 'फोनमधून फोटो किंवा ३० सेकंदांचा व्हिडिओ निवडा' : 'Pick a photo or 30-sec video from your phone'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final media = await ChatMediaService().pickMediaFromGallery();
                  if (!mounted) return;
                  if (media != null) {
                    final isVideo = ChatMediaService.isVideoFile(media.path);
                    if (isVideo) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StatusVideoPreviewScreen(
                            videoFile: media,
                            onSendStatus: (caption, isMuted, privacy, excludeIds, includeIds, chips) {
                              _publishMediaStatus(
                                media,
                                caption,
                                isVideo: true,
                                privacy: privacy,
                                privacyExcludeIds: excludeIds,
                                privacyIncludeIds: includeIds,
                                actionChips: chips,
                              );
                            },
                          ),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StatusCameraPreviewScreen(
                            imageFile: media,
                            onSendStatus: (caption, privacy, excludeIds, includeIds, chips) {
                              _publishMediaStatus(
                                media,
                                caption,
                                privacy: privacy,
                                privacyExcludeIds: excludeIds,
                                privacyIncludeIds: includeIds,
                                actionChips: chips,
                              );
                            },
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _createNewTextStatus() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const CreateStatusScreen()),
    );

    if (result != null && mounted) {
      _publishTextStatus(
        result['text'] as String? ?? '',
        result['color'] as Color? ?? const Color(0xFF008069),
        privacy: (result['privacy'] as StatusPrivacy?) ?? StatusPrivacy.myContacts,
        privacyExcludeIds: (result['privacyExcludeIds'] as List<String>?) ?? [],
        privacyIncludeIds: (result['privacyIncludeIds'] as List<String>?) ?? [],
        actionChips: (result['actionChips'] as List<StatusActionChip>?) ?? [],
      );
    }
  }

  void _openContactStory(UserStatusGroup contact) {
    final name = contact.userName.isNotEmpty ? contact.userName : 'Farmer Friend';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';

    final stories = contact.activeStories.map((s) {
      return StatusStoryItem(
        id: s.id,
        text: s.displayText,
        backgroundColor: s.backgroundColor,
        imageUrl: s.isVideo ? null : (s.localFilePath ?? s.mediaUrl),
        videoUrl: s.isVideo ? (s.localFilePath ?? s.mediaUrl) : null,
        isVideo: s.isVideo,
        time: s.formattedTime,
        localFilePath: s.localFilePath,
        viewCount: s.viewCount,
        actionChips: s.actionChips,
      );
    }).toList();


    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatusStoryViewer(
          name: name,
          avatarInitial: initial,
          stories: stories,
          isMyStory: false,
          onStoryViewed: (storyId) {
            context.read<StatusNotifier>().markStoryViewed(storyId);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final channelNotifier = context.watch<ChannelNotifier>();
    final statusNotifier = context.watch<StatusNotifier>();
    final lang = auth.currentLanguage;
    final isMr = lang == 'mr';
    final rawName = auth.currentUser?.fullName ?? auth.storage.userName;
    final String userName = (rawName != null && rawName.trim().isNotEmpty) ? rawName.trim() : (isMr ? 'माझे स्टेटस' : 'My status');

    final channels = channelNotifier.channels;
    final myGroup = statusNotifier.myStatusGroup;
    final hasMyStatus = statusNotifier.hasMyActiveStatus;
    final contacts = statusNotifier.contactStatusGroups;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'अपडेट्स' : 'Updates',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
            tooltip: isMr ? 'कॅमेरा स्टेटस' : 'Camera Status',
            onPressed: () async {
              final photo = await ChatMediaService().pickFromCamera();
              if (!mounted) return;
              if (photo != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StatusCameraPreviewScreen(
                      imageFile: photo,
                      onSendStatus: (caption, privacy, excludeIds, includeIds, chips) {
                        _publishMediaStatus(
                          photo,
                          caption,
                          privacy: privacy,
                          privacyExcludeIds: excludeIds,
                          privacyIncludeIds: includeIds,
                          actionChips: chips,
                        );
                      },
                    ),
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (val) {
              if (val == 'privacy') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
                );
              } else if (val == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              } else if (val == 'find_ch') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChannelsFeedScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'privacy', child: Text(isMr ? 'स्टेटस गोपनीयता' : 'Status privacy')),
              PopupMenuItem(value: 'find_ch', child: Text(isMr ? 'चॅनल्स शोधा' : 'Create or find channels')),
              PopupMenuItem(value: 'settings', child: Text(isMr ? 'सेटिंग्ज' : 'Settings')),
            ],
          ),
        ],
      ),
      body: Material(
        color: Colors.transparent,
        child: RefreshIndicator(
          color: AppColors.secondary,
          onRefresh: () async {
            await Future.wait([
              channelNotifier.fetchPublicChannels(),
              statusNotifier.fetchFeed(),
            ]);
          },
          child: ListView(
            children: [
              // ── Status Section Header ─────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8, right: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isMr ? 'स्टेटस' : 'Status',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const Icon(Icons.more_vert, size: 20, color: Color(0xFF64748B)),
                  ],
                ),
              ),

              // My Status Tile
              ListTile(
                leading: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: hasMyStatus
                            ? Border.all(color: const Color(0xFF25D366), width: 2.5)
                            : null,
                      ),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFFE8F5E9),
                        child: Text(
                          userName.isNotEmpty ? userName[0].toUpperCase() : 'M',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 20),
                        ),
                      ),
                    ),
                    if (!hasMyStatus)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add, size: 16, color: Colors.white),
                        ),
                      ),
                  ],
                ),
                title: Text(
                  userName == (isMr ? 'माझे स्टेटस' : 'My status') ? userName : '$userName (${isMr ? 'माझे स्टेटस' : 'My Status'})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Text(
                  hasMyStatus && myGroup?.latestStory != null
                      ? _formatRelativeTime(myGroup!.latestStory!.createdAt, isMr)
                      : (isMr ? 'शेतातील फोटो किंवा मजकूर टाका' : 'Tap to add status update'),
                  style: TextStyle(
                    fontSize: 13,
                    color: hasMyStatus ? const Color(0xFF25D366) : const Color(0xFF64748B),
                    fontWeight: hasMyStatus ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  if (hasMyStatus) {
                    _openMyStatusViewer(userName);
                  } else {
                    _showAddStatusOptions(lang);
                  }
                },
              ),

              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  isMr ? 'नवीन अपडेट्स' : 'RECENT UPDATES',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                ),
              ),

              // Contact Statuses
              if (statusNotifier.isLoading && contacts.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator(color: AppColors.secondary)),
                )
              else if (contacts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    isMr ? 'तुमच्या संपर्कातील कोणीही नवीन स्टेटस ठेवलेले नाही' : 'No recent updates from your contacts',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                )
              else
                ...contacts.map((contact) {
                  final name = contact.userName.isNotEmpty
                      ? contact.userName
                      : (isMr ? 'शेतकरी मित्र' : 'Farmer Friend');
                  final latestStory = contact.latestStory;
                  final timeText = latestStory != null
                      ? _formatRelativeTime(latestStory.createdAt, isMr)
                      : (isMr ? 'आज' : 'Today');

                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: contact.allViewed ? Colors.grey.shade400 : const Color(0xFF25D366),
                          width: 2.2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 23,
                        backgroundColor: const Color(0xFFE8F5E9),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: Text(
                      '$timeText • ${contact.activeStories.length} ${contact.activeStories.length > 1 ? (isMr ? 'अपडेट्स' : 'updates') : (isMr ? 'अपडेट' : 'update')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    onTap: () => _openContactStory(contact),
                  );
                }),

              const Divider(height: 24, thickness: 1),

              // ── Channels Section ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMr ? 'चॅनल्स' : 'Channels',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isMr ? 'महत्त्वाच्या विषयांवरील माहिती मिळवा' : 'Stay updated on topics that matter to you',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ChannelsFeedScreen()),
                        );
                      },
                      child: Text(
                        isMr ? 'शोधा' : 'Explore',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                      ),
                    ),
                  ],
                ),
              ),

              // Dynamic Channels from Backend API
              if (channelNotifier.isLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: AppColors.secondary)),
                )
              else if (channels.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.campaign_outlined, size: 48, color: Color(0xFF94A3B8)),
                      const SizedBox(height: 8),
                      Text(
                        isMr ? 'सध्या कोणतेही चॅनेल उपलब्ध नाहीत' : 'No channels available right now',
                        style: const TextStyle(color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                )
              else
                ...channels.map((ch) {
                  return ListTile(
                    leading: const CircleAvatar(
                      radius: 25,
                      backgroundColor: Color(0xFFE8F5E9),
                      child: Icon(Icons.campaign_rounded, color: AppColors.primary, size: 26),
                    ),
                    title: Text(
                      ch.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: Text(
                      '${ch.category} • ${ch.subscriberCount} followers',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => channelNotifier.toggleSubscribe(ch.id, ch.isSubscribed),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ch.isSubscribed ? Colors.grey.shade200 : const Color(0xFF008069),
                        foregroundColor: ch.isSubscribed ? Colors.black87 : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        elevation: 0,
                      ),
                      child: Text(ch.isSubscribed ? 'Following' : 'Follow', style: const TextStyle(fontSize: 12)),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ChannelViewScreen(channel: ch)),
                      );
                    },
                  );
                }),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
