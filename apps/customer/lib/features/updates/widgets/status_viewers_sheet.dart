import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StatusViewerItem {
  final String name;
  final String? phone;
  final String? avatarUrl;
  final DateTime viewedAt;

  const StatusViewerItem({
    required this.name,
    this.phone,
    this.avatarUrl,
    required this.viewedAt,
  });
}

class StatusViewersSheet extends StatelessWidget {
  final int viewsCount;
  final List<StatusViewerItem> viewers;
  final VoidCallback onDelete;
  final VoidCallback? onShare;

  const StatusViewersSheet({
    super.key,
    required this.viewsCount,
    required this.viewers,
    required this.onDelete,
    this.onShare,
  });

  static void show(
    BuildContext context, {
    required int viewsCount,
    required List<StatusViewerItem> viewers,
    required VoidCallback onDelete,
    VoidCallback? onShare,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatusViewersSheet(
        viewsCount: viewsCount,
        viewers: viewers,
        onDelete: onDelete,
        onShare: onShare,
      ),
    );
  }

  String _formatViewedTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return DateFormat('h:mm a').format(dt);
    return DateFormat('MMM d, h:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.55,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.visibility_outlined, size: 20, color: Color(0xFF008069)),
                    const SizedBox(width: 8),
                    Text(
                      'Viewed by $viewsCount',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (onShare != null)
                      IconButton(
                        icon: const Icon(Icons.share_outlined, color: Color(0xFF64748B), size: 20),
                        tooltip: 'Share status',
                        onPressed: () {
                          Navigator.pop(context);
                          onShare!();
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      tooltip: 'Delete status',
                      onPressed: () {
                        Navigator.pop(context);
                        onDelete();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Viewers list
          Expanded(
            child: viewers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.remove_red_eye_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'No views yet',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'When contacts view your status, they will appear here',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: viewers.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
                    itemBuilder: (ctx, idx) {
                      final viewer = viewers[idx];
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF008069).withOpacity(0.12),
                          backgroundImage: viewer.avatarUrl != null ? NetworkImage(viewer.avatarUrl!) : null,
                          child: viewer.avatarUrl == null
                              ? Text(
                                  viewer.name.isNotEmpty ? viewer.name[0].toUpperCase() : 'F',
                                  style: const TextStyle(
                                    color: Color(0xFF008069),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                )
                              : null,
                        ),
                        title: Text(
                          viewer.name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: viewer.phone != null
                            ? Text(
                                viewer.phone!,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              )
                            : null,
                        trailing: Text(
                          _formatViewedTime(viewer.viewedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
