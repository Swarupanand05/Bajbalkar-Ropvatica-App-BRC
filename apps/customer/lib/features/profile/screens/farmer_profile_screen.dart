import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../state/farmer_notifier.dart';
import '../../auth/state/auth_notifier.dart';
import '../../auth/screens/profile_setup_screen.dart';
import '../../auth/screens/whatsapp_welcome_screen.dart';
import '../../chat/state/chat_notifier.dart';
import '../../chat/screens/chat_backup_screen.dart';
import 'add_crop_dialog.dart';

class FarmerProfileScreen extends StatefulWidget {
  const FarmerProfileScreen({super.key});

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<FarmerNotifier>().fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final farmer = context.watch<FarmerNotifier>();
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;
    final prof = farmer.profile;

    final isMr = lang == 'mr';

    final displayName = auth.currentUser?.fullName?.isNotEmpty == true
        ? auth.currentUser!.fullName!
        : (auth.storage.userName?.isNotEmpty == true ? auth.storage.userName! : (isMr ? 'शेतकरी मित्र' : 'Farmer'));

    final displayPhone = auth.currentUser?.phoneNumber.isNotEmpty == true
        ? auth.currentUser!.phoneNumber
        : (auth.storage.userPhone ?? '');

    final displayDistrict = auth.storage.userDistrict?.isNotEmpty == true
        ? auth.storage.userDistrict!
        : (prof?.district.isNotEmpty == true ? prof!.district : '');

    final displayVillage = auth.storage.userVillage?.isNotEmpty == true
        ? auth.storage.userVillage!
        : (prof?.village.isNotEmpty == true ? prof!.village : '');

    final displayAcres = auth.storage.userAcres;
    final avatarPath = auth.storage.userAvatar;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(AppStrings.tr('profile', lang: lang), style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: isMr ? 'प्रोफाइल संपादित करा' : 'Edit Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileSetupScreen(phoneNumber: displayPhone),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: isMr ? 'बाहेर पडा' : 'Logout',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(
                    isMr ? 'बाहेर पडायचे आहे का?' : 'Log out of Bajbalkar Nursery?',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  content: Text(
                    isMr
                        ? 'आपला स्थानिक चॅट डेटा या डिव्हाइसवर सुरक्षित राहील. आपण मोबाइल नंबरद्वारे पुन्हा कधीही लॉग इन करू शकता.'
                        : 'Your local chat database and offline consults will stay saved on this device. You can log back in with your mobile number anytime.',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Color(0xFF008069))),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, elevation: 0),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(isMr ? 'बाहेर पडा' : 'Log out', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                if (context.mounted) {
                  context.read<ChatNotifier>().clearConversations();
                }
                await auth.logout();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WhatsAppWelcomeScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: farmer.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Farmer Identification Card
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withValues(alpha: 0.12),
                          ),
                          child: ClipOval(
                            child: avatarPath != null && File(avatarPath).existsSync()
                                ? Image.file(File(avatarPath), fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded, size: 40, color: AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                              if (displayPhone.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(displayPhone, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'ID: ${prof?.customerId ?? "ROP-${auth.storage.userId?.substring(0, 5).toUpperCase() ?? "0001"}"}',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      displayVillage.isNotEmpty || displayDistrict.isNotEmpty
                                          ? (displayVillage.isNotEmpty && displayDistrict.isNotEmpty
                                              ? '$displayVillage, $displayDistrict'
                                              : (displayVillage.isNotEmpty ? displayVillage : displayDistrict))
                                          : (isMr ? 'स्थान नोंदवलेले नाही' : 'Location not set'),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 1. My Crops Card — Dynamic Multi-Crop Support (Rule 27)
                Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFE8F5E9),
                          Colors.white,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.eco_rounded, color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isMr ? 'माझी पिके' : 'My Crops Portfolio',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                                  ),
                                  Text(
                                    isMr ? 'सल्ल्यासाठी नोंदवलेली सर्व पिके' : 'Registered crops for expert consultations',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                              tooltip: isMr ? 'पीक जोडा' : 'Add Crop',
                              onPressed: () {
                                showDialog(context: context, builder: (_) => const AddCropDialog());
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // List of farmer crops
                        if (farmer.crops.isNotEmpty)
                          ...farmer.crops.map((crop) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          crop.name,
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                        ),
                                        Text(
                                          '${crop.variety.isNotEmpty ? crop.variety : (isMr ? "सुधारीत वाण" : "Standard")} • ${crop.areaAcres} ${isMr ? "एकर" : "Acres"}',
                                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            crop.currentStage,
                                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                          tooltip: isMr ? 'काढून टाका' : 'Remove',
                                          onPressed: () => farmer.deleteCrop(crop.id),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ))
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      auth.storage.userCropName ?? (isMr ? 'सोयाबीन' : 'Soybean'),
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                    ),
                                    Text(
                                      '$displayAcres ${isMr ? "एकर" : "Acres"}',
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.add, size: 14),
                                  label: Text(isMr ? 'पीक जोडा' : 'Add', style: const TextStyle(fontSize: 11)),
                                  onPressed: () {
                                    showDialog(context: context, builder: (_) => const AddCropDialog());
                                  },
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            showDialog(context: context, builder: (_) => const AddCropDialog());
                          },
                          icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                          label: Text(
                            isMr ? '+ आणखी पीक जोडा' : '+ Add Another Crop',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary, width: 1.2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            minimumSize: const Size(double.infinity, 38),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Farm Holding Parameters
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMr ? 'जमीन व मातीची माहिती' : 'Land & Soil Characteristics',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildParamChip(isMr ? 'एकूण जमीन' : 'Total Land', '$displayAcres ${isMr ? "एकर" : "Acres"}', Icons.landscape_rounded),
                            _buildParamChip(isMr ? 'सिंचन' : 'Irrigation', prof?.irrigationType.toUpperCase() ?? 'DRIP', Icons.water_drop_rounded),
                            _buildParamChip(isMr ? 'माती' : 'Soil', prof?.soilType.toUpperCase() ?? 'BLACK', Icons.layers_rounded),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // WhatsApp Chat Backup Tile
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.cloud_sync_rounded, color: AppColors.primary, size: 24),
                    ),
                    title: Text(
                      isMr ? 'चॅट बॅकअप' : 'Chat Backup',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    subtitle: Text(
                      isMr ? 'मेसेज आणि फोटो गुगल ड्राइव्हवर सुरक्षित ठेवा' : 'Keep messages and media backed up to Google Drive',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ChatBackupScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Active Crops Portfolio
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.tr('activeCrops', lang: lang),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(AppStrings.tr('addCrop', lang: lang)),
                      onPressed: () {
                        showDialog(context: context, builder: (_) => const AddCropDialog());
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                if ((prof?.crops.isEmpty ?? true) && (auth.storage.userCropName == null || auth.storage.userCropName!.isEmpty))
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(Icons.grass_rounded, size: 48, color: Color(0xFF94A3B8)),
                            const SizedBox(height: 8),
                            Text(isMr ? 'हंगामानुसार कोणतीही पिके जोडलेली नाहीत' : 'No seasonal crops added', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(isMr ? 'टोमॅटो, कांदा इ. पिके जोडा' : 'Add Tomato, Onion, etc.'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => showDialog(context: context, builder: (_) => const AddCropDialog()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  // Primary registered crop card
                  if (auth.storage.userCropName != null && auth.storage.userCropName!.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE8F5E9),
                          child: Icon(Icons.eco_rounded, color: AppColors.primary),
                        ),
                        title: Text(auth.storage.userCropName!, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          isMr ? '$displayAcres एकर • चालू पीक' : '$displayAcres Acres • Active Crop',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isMr ? 'नोंदणीकृत' : 'Registered',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                          ),
                        ),
                      ),
                    ),
                  if (prof?.crops != null)
                    ...prof!.crops.map((c) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.withValues(alpha: 0.15),
                            child: const Icon(Icons.eco, color: Colors.green),
                          ),
                          title: Text('${c.name} (${c.variety})', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${c.areaAcres} Acres • Stage: ${c.currentStage}'),
                          trailing: PopupMenuButton<String>(
                            onSelected: (newStage) => farmer.updateCropStage(c.id, newStage),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'vegetative', child: Text('Vegetative')),
                              PopupMenuItem(value: 'flowering', child: Text('Flowering')),
                              PopupMenuItem(value: 'fruit_setting', child: Text('Fruit Setting')),
                              PopupMenuItem(value: 'harvest', child: Text('Harvesting')),
                            ],
                            child: Chip(
                              label: Text(c.currentStage, style: const TextStyle(fontSize: 11)),
                              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                      )),
                ],

                const SizedBox(height: 14),
                // Bajbalkar Branding & Helpline Card
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(shape: BoxShape.circle),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/app_logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.eco, color: AppColors.primary, size: 32),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'बजबळकर रोपवाटिका & कन्सल्टन्सी',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryDark),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'एक विश्वासाचे ठिकाण · शेतकरी हेल्पलाइन',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                              ),
                              SizedBox(height: 4),
                              Text(
                                '📞 9765797782 / 9673747158',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _buildParamChip(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondaryLight)),
      ],
    );
  }
}
