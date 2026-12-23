import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/consultant_colors.dart';
import '../state/triage_notifier.dart';
import '../models/ticket_models.dart';

class PrescriptionBuilderScreen extends StatefulWidget {
  final AdvisoryTicket ticket;
  const PrescriptionBuilderScreen({super.key, required this.ticket});

  @override
  State<PrescriptionBuilderScreen> createState() => _PrescriptionBuilderScreenState();
}

class _PrescriptionBuilderScreenState extends State<PrescriptionBuilderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _diagnosisCtrl  = TextEditingController();
  final _chemicalCtrl   = TextEditingController();
  final _bioCtrl        = TextEditingController();
  final _dosageCtrl     = TextEditingController();
  final _methodCtrl     = TextEditingController(text: 'Foliar spray using knapsack sprayer');
  final _notesCtrl      = TextEditingController();
  String _severity      = 'Moderate';
  int    _followUpDays  = 7;
  bool   _isSubmitting  = false;

  final _severities = ['Mild', 'Moderate', 'Severe', 'Critical'];

  // Quick-fill templates for common diseases
  static const _templates = {
    'Early Blight (Tomato)': {
      'diagnosis': 'Alternaria solani — Early Blight',
      'chemical': 'Mancozeb 75% WP @ 2.5 g/L or Azoxystrobin 23% SC @ 1 ml/L',
      'bio': 'Trichoderma viride 1% WP @ 4 g/L soil drench',
      'dosage': 'Spray at 7-day intervals. 2–3 rounds.',
      'method': 'Foliar spray in early morning or evening',
    },
    'Powdery Mildew (Grapes)': {
      'diagnosis': 'Erysiphe necator — Powdery Mildew',
      'chemical': 'Hexaconazole 5% SC @ 2 ml/L or Tebuconazole 25.9% EC @ 1 ml/L',
      'bio': 'Bacillus subtilis WP @ 3 g/L',
      'dosage': '2 sprays at 10-day interval. Start at early sign.',
      'method': 'Foliar spray ensuring complete coverage including underside of leaves',
    },
    'Downy Mildew (Onion)': {
      'diagnosis': 'Peronospora destructor — Downy Mildew',
      'chemical': 'Metalaxyl 8% + Mancozeb 64% WP @ 3 g/L',
      'bio': 'Pseudomonas fluorescens 1% WP @ 5 g/L',
      'dosage': 'Spray at first sign. Repeat in 10 days. Avoid waterlogging.',
      'method': 'Foliar spray. Do not spray during heavy dew or rain.',
    },
    'Yellow Rust (Wheat)': {
      'diagnosis': 'Puccinia striiformis — Yellow Rust',
      'chemical': 'Propiconazole 25% EC @ 1 ml/L',
      'bio': 'Trichoderma viride @ 4 g/L',
      'dosage': 'Spray at flag leaf stage. Repeat if needed.',
      'method': 'Foliar spray when temperature < 30°C',
    },
  };

  void _applyTemplate(String templateKey) {
    final t = _templates[templateKey]!;
    setState(() {
      _diagnosisCtrl.text = t['diagnosis']!;
      _chemicalCtrl.text  = t['chemical']!;
      _bioCtrl.text       = t['bio']!;
      _dosageCtrl.text    = t['dosage']!;
      _methodCtrl.text    = t['method']!;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final prescription = Prescription(
      id: '',
      diagnosedIssue: _diagnosisCtrl.text.trim(),
      severity: _severity,
      chemicalTreatment: _chemicalCtrl.text.trim(),
      bioTreatment: _bioCtrl.text.trim(),
      dosageInstructions: _dosageCtrl.text.trim(),
      applicationMethod: _methodCtrl.text.trim(),
      followUpDays: _followUpDays,
      notes: _notesCtrl.text.trim(),
    );

    final ok = await context.read<TriageNotifier>().submitPrescription(widget.ticket.id, prescription);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '✅ Prescription submitted! Farmer notified.' : '❌ Submission failed'),
        backgroundColor: ok ? ConsultantColors.statusResolved : Colors.red,
      ));
      if (ok) {
        Navigator.pop(context);
        Navigator.pop(context);
      }
    }
    setState(() => _isSubmitting = false);
  }

  @override
  void dispose() {
    _diagnosisCtrl.dispose(); _chemicalCtrl.dispose();
    _bioCtrl.dispose();       _dosageCtrl.dispose();
    _methodCtrl.dispose();    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ConsultantColors.backgroundLight,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prescription Builder', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Diagnosis + Chemical / Bio Treatment', style: TextStyle(fontSize: 10, color: Colors.white60)),
          ],
        ),
        backgroundColor: ConsultantColors.primary,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Ticket reference
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ConsultantColors.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.eco_rounded, color: ConsultantColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${widget.ticket.farmerName} · ${widget.ticket.cropName} — ${widget.ticket.title}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick fill templates
            const Text('Quick-fill Templates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: ConsultantColors.textSecondary)),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _templates.keys.map((key) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(key, style: const TextStyle(fontSize: 11)),
                    onPressed: () => _applyTemplate(key),
                    backgroundColor: ConsultantColors.primary.withValues(alpha: 0.1),
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Diagnosis
            _Field('Diagnosed Issue *', _diagnosisCtrl,
                hint: 'e.g. Alternaria solani — Early Blight',
                maxLines: 2, required: true),
            const SizedBox(height: 12),

            // Severity
            const Text('Severity *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            Row(
              children: _severities.map((s) {
                final selected = _severity == s;
                final color = s == 'Critical' ? Colors.purple
                    : s == 'Severe' ? Colors.red
                    : s == 'Moderate' ? Colors.orange
                    : Colors.green;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(s, style: TextStyle(fontSize: 11, color: selected ? Colors.white : color)),
                      selected: selected,
                      selectedColor: color,
                      backgroundColor: color.withValues(alpha: 0.08),
                      onSelected: (_) => setState(() => _severity = s),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Chemical Treatment
            _Field('Chemical Treatment', _chemicalCtrl,
                hint: 'e.g. Mancozeb 75% WP @ 2.5 g/L',
                maxLines: 2),
            const SizedBox(height: 12),

            // Bio Treatment
            _Field('Bio / Organic Treatment', _bioCtrl,
                hint: 'e.g. Trichoderma viride @ 4 g/L',
                maxLines: 2),
            const SizedBox(height: 12),

            // Dosage Instructions
            _Field('Dosage & Frequency *', _dosageCtrl,
                hint: 'e.g. Spray at 7-day intervals. 2–3 rounds.',
                maxLines: 2, required: true),
            const SizedBox(height: 12),

            // Application Method
            _Field('Application Method', _methodCtrl,
                hint: 'e.g. Foliar spray using knapsack sprayer',
                maxLines: 2),
            const SizedBox(height: 12),

            // Follow-up Days
            const Text('Follow-up After (days)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            Row(
              children: [3, 5, 7, 10, 14].map((d) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('$d d', style: TextStyle(
                    fontSize: 12,
                    color: _followUpDays == d ? Colors.white : ConsultantColors.primary,
                  )),
                  selected: _followUpDays == d,
                  selectedColor: ConsultantColors.primary,
                  onSelected: (_) => setState(() => _followUpDays = d),
                ),
              )).toList(),
            ),
            const SizedBox(height: 12),

            // Notes
            _Field('Additional Notes', _notesCtrl,
                hint: 'Precautions, weather conditions, etc.',
                maxLines: 3),
            const SizedBox(height: 28),

            // Submit
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: _isSubmitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
                label: Text(_isSubmitting ? 'Submitting…' : 'Send Prescription to Farmer',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ConsultantColors.emerald,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isSubmitting ? null : _submit,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final int maxLines;
  final bool required;

  const _Field(this.label, this.ctrl, {required this.hint, this.maxLines = 1, this.required = false});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: required ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null : null,
    );
  }
}
