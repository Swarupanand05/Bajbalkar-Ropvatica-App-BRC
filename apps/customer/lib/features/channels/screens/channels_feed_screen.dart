import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../state/channel_notifier.dart';
import '../../auth/state/auth_notifier.dart';
import 'channel_view_screen.dart';

class ChannelsFeedScreen extends StatefulWidget {
  const ChannelsFeedScreen({super.key});

  @override
  State<ChannelsFeedScreen> createState() => _ChannelsFeedScreenState();
}

class _ChannelsFeedScreenState extends State<ChannelsFeedScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ChannelNotifier>().fetchPublicChannels();
    });
  }

  @override
  Widget build(BuildContext context) {
    final channels = context.watch<ChannelNotifier>();
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(AppStrings.tr('channels', lang: lang)),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => channels.fetchPublicChannels(),
          ),
        ],
      ),
      body: channels.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : channels.channels.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.campaign_outlined, size: 72, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      const Text('No Broadcast Channels Available', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: channels.channels.length,
                  itemBuilder: (context, index) {
                    final ch = channels.channels[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ChannelViewScreen(channel: ch)),
                          );
                        },
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                          child: const Icon(Icons.campaign_rounded, color: AppColors.primary),
                        ),
                        title: Text(ch.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${ch.category} • ${ch.subscriberCount} followers'),
                        trailing: ElevatedButton(
                          onPressed: () => channels.toggleSubscribe(ch.id, ch.isSubscribed),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ch.isSubscribed ? Colors.grey.shade200 : AppColors.primary,
                            foregroundColor: ch.isSubscribed ? Colors.black87 : Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            elevation: 0,
                          ),
                          child: Text(ch.isSubscribed ? 'Following' : 'Follow', style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
