import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/consultant_colors.dart';
import '../auth/state/auth_notifier.dart';
import '../auth/screens/language_selection_screen.dart';

class ConsultantProfileScreen extends StatelessWidget {
  const ConsultantProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();

    return Scaffold(
      backgroundColor: ConsultantColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: ConsultantColors.primary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Avatar with App Logo
          Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/app_logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => CircleAvatar(
                    radius: 50,
                    backgroundColor: ConsultantColors.primary.withValues(alpha: 0.12),
                    child: const Icon(Icons.support_agent_rounded, size: 54, color: ConsultantColors.primary),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('बजबळकर रोपवाटिका & कन्सल्टन्सी', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ConsultantColors.primary)),
          ),
          const SizedBox(height: 2),
          const Center(
            child: Text('Dr. Consultant (Agronomist)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: ConsultantColors.textSecondary)),
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: ConsultantColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(auth.userRole,
                  style: const TextStyle(color: ConsultantColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
          const SizedBox(height: 24),

          const _ProfileTile(icon: Icons.phone_rounded, label: 'Helpline Contacts', value: '9765797782 / 9673747158'),
          const _ProfileTile(icon: Icons.email_rounded, label: 'Email', value: 'consultant@ropvatika.in'),
          const _ProfileTile(icon: Icons.location_on_rounded, label: 'Zone', value: 'Maharashtra — Pune Division'),
          const _ProfileTile(icon: Icons.eco_rounded, label: 'Specialization', value: 'Horticulture & Viticulture'),
          const _ProfileTile(icon: Icons.school_rounded, label: 'Qualification', value: 'M.Sc. Agriculture (Pune Agri University)'),

          const Divider(height: 36),

          // Settings tiles
          _ActionTile(Icons.language_rounded, 'Language', () {}),
          _ActionTile(Icons.notifications_rounded, 'Notifications', () {}),
          _ActionTile(Icons.security_rounded, 'Privacy & Security', () {}),
          _ActionTile(Icons.info_rounded, 'App Version', () {}),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout_rounded, color: Colors.red),
              label: const Text('Sign Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                await context.read<AuthNotifier>().logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
                    (_) => false,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: ConsultantColors.primary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: ConsultantColors.textMuted)),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      );
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionTile(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: ConsultantColors.primary),
        title: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: ConsultantColors.textMuted),
        onTap: onTap,
      );
}
