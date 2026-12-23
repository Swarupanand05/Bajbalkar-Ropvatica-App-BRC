import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../models/advisory_models.dart';
import '../state/advisory_notifier.dart';
import '../../auth/state/auth_notifier.dart';
import 'widgets/prescription_card.dart';
import 'new_consultation_screen.dart';

class CropHealthScreen extends StatefulWidget {
  const CropHealthScreen({super.key});

  @override
  State<CropHealthScreen> createState() => _CropHealthScreenState();
}

class _CropHealthScreenState extends State<CropHealthScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        final adv = context.read<AdvisoryNotifier>();
        adv.fetchMyTickets();
        adv.fetchWeatherSprayWindow();
      }
    });
  }

  void _showRatingDialog(String ticketId) {
    int selectedRating = 5;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Text('Rate Agronomist Advice'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Did the suggested spray control the pest/disease?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: AppColors.accentGold,
                      size: 32,
                    ),
                    onPressed: () => setDlgState(() => selectedRating = index + 1),
                  );
                }),
              ),
              TextField(
                controller: commentCtrl,
                decoration: const InputDecoration(
                  hintText: 'Add feedback (e.g. Leaf spot stopped in 3 days)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                context.read<AdvisoryNotifier>().rateAndCloseTicket(
                      ticketId,
                      selectedRating,
                      commentCtrl.text,
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Submit & Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherSprayCard(SprayWindowAdvisory? spray, bool isMr) {
    if (spray == null) return const SizedBox.shrink();

    final isOptimal = spray.isOptimal;
    final badgeColor = isOptimal ? Colors.green : Colors.orange;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: badgeColor.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.wb_sunny_rounded, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isMr ? 'हवामान आधारित फवारणी वेळ' : 'Safe Spray Window',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  spray.spraySuitabilityStatus,
                  style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildWeatherMetric(Icons.thermostat_rounded, '${spray.temperatureCelsius}°C', isMr ? 'तापमान' : 'Temp'),
              _buildWeatherMetric(Icons.water_drop_rounded, '${spray.relativeHumidityPercentage}%', isMr ? 'आर्द्रता' : 'Humidity'),
              _buildWeatherMetric(Icons.air_rounded, '${spray.windSpeedKmh} km/h', isMr ? 'वारा' : 'Wind'),
              _buildWeatherMetric(Icons.umbrella_rounded, '${spray.rainProbabilityPercentage}%', isMr ? 'पाऊस' : 'Rain'),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.access_time_filled_rounded, color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  spray.recommendedSprayTimeWindow,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            spray.agronomistWarning,
            style: const TextStyle(fontSize: 11, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 16, color: Colors.grey[700]),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final advisory = context.watch<AdvisoryNotifier>();
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;
    final isMr = lang == 'mr';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(AppStrings.tr('advisory', lang: lang)),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              advisory.fetchMyTickets();
              advisory.fetchWeatherSprayWindow();
            },
          ),
        ],
      ),
      body: advisory.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                _buildWeatherSprayCard(advisory.sprayAdvisory, isMr),
                if (advisory.tickets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 30),
                        Icon(Icons.healing_rounded, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          isMr ? 'सध्या कोणतीही सक्रिय समस्या नाही' : 'No Active Crop Consultations',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isMr
                              ? 'पानांवर डाग, कीड किंवा पिवळेपणा दिसल्यास लगेच फोटो काढून कृषितज्ज्ञांचा सल्ला घ्या.'
                              : 'Notice leaf spots, pests, or yellowing on your plants? Get instant advice from our agricultural specialists.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondaryLight),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add_a_photo_rounded),
                          label: Text(AppStrings.tr('consultAgronomist', lang: lang)),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  )
                else
                  ...advisory.tickets.map((ticket) {
                    if (ticket.prescription != null) {
                      return PrescriptionCard(
                        prescription: ticket.prescription!,
                        ticketNumber: ticket.ticketNumber,
                        onRateTap: ticket.status != 'Closed' ? () => _showRatingDialog(ticket.id) : null,
                      );
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.withValues(alpha: 0.15),
                          child: const Icon(Icons.pending_actions_rounded, color: Colors.orange),
                        ),
                        title: Text(ticket.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${ticket.cropName} • Status: ${ticket.status}'),
                        trailing: Text(ticket.ticketNumber, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      ),
                    );
                  }),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(AppStrings.tr('consultAgronomist', lang: lang), style: const TextStyle(color: Colors.white)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
          );
        },
      ),
    );
  }
}
