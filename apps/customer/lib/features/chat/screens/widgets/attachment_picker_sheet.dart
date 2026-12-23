import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AttachmentPickerSheet extends StatelessWidget {
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;
  final VoidCallback onDocumentTap;
  final VoidCallback onLocationTap;
  final VoidCallback onContactTap;
  final VoidCallback onConsultTap;

  const AttachmentPickerSheet({
    super.key,
    required this.onCameraTap,
    required this.onGalleryTap,
    required this.onDocumentTap,
    required this.onLocationTap,
    required this.onContactTap,
    required this.onConsultTap,
  });

  Widget _buildItem(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 20,
        alignment: WrapAlignment.center,
        children: [
          _buildItem(
            context,
            icon: Icons.camera_alt_rounded,
            label: 'Camera',
            color: const Color(0xFFD33682),
            onTap: onCameraTap,
          ),
          _buildItem(
            context,
            icon: Icons.photo_library_rounded,
            label: 'Gallery',
            color: const Color(0xFFAC44CF),
            onTap: onGalleryTap,
          ),
          _buildItem(
            context,
            icon: Icons.insert_drive_file_rounded,
            label: 'Document',
            color: const Color(0xFF5F66CD),
            onTap: onDocumentTap,
          ),
          _buildItem(
            context,
            icon: Icons.location_on_rounded,
            label: 'Location',
            color: const Color(0xFF0F9D58),
            onTap: onLocationTap,
          ),
          _buildItem(
            context,
            icon: Icons.person_rounded,
            label: 'Contact',
            color: const Color(0xFF007ECC),
            onTap: onContactTap,
          ),
          _buildItem(
            context,
            icon: Icons.eco_rounded,
            label: 'Crop Health',
            color: AppColors.primary,
            onTap: onConsultTap,
          ),
        ],
      ),
    );
  }
}

