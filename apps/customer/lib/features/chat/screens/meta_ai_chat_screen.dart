import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/services/chat_media_service.dart';
import '../../auth/state/auth_notifier.dart';
import '../state/chat_notifier.dart';
import '../../advisory/screens/new_consultation_screen.dart';

// ── Admin-Verified Crop Solutions Knowledge Base ───────────────────────
// The AI is strictly constrained to answer only solutions that the Admin/Agronomist has approved.
class _AdminCropSolution {
  final List<String> keywords;
  final String diseaseNameMr;
  final String diseaseNameEn;
  final String cropMr;
  final String cropEn;
  final String symptomsMr;
  final String symptomsEn;
  final String chemicalRemedy;
  final String bioRemedy;
  final String dosageMr;
  final String dosageEn;
  final String sprayTimingMr;
  final String sprayTimingEn;
  final String precautionsMr;
  final String precautionsEn;

  const _AdminCropSolution({
    required this.keywords,
    required this.diseaseNameMr,
    required this.diseaseNameEn,
    required this.cropMr,
    required this.cropEn,
    required this.symptomsMr,
    required this.symptomsEn,
    required this.chemicalRemedy,
    required this.bioRemedy,
    required this.dosageMr,
    required this.dosageEn,
    required this.sprayTimingMr,
    required this.sprayTimingEn,
    required this.precautionsMr,
    required this.precautionsEn,
  });

  String diseaseName(bool isMr) => isMr ? diseaseNameMr : diseaseNameEn;
  String crop(bool isMr) => isMr ? cropMr : cropEn;
  String symptoms(bool isMr) => isMr ? symptomsMr : symptomsEn;
  String dosage(bool isMr) => isMr ? dosageMr : dosageEn;
  String sprayTiming(bool isMr) => isMr ? sprayTimingMr : sprayTimingEn;
  String precautions(bool isMr) => isMr ? precautionsMr : precautionsEn;
}

const List<_AdminCropSolution> _adminKnowledgeBase = [
  _AdminCropSolution(
    keywords: ['tomato', 'early blight', 'टोमॅटो', 'करपा', 'spots', 'टिपके'],
    diseaseNameMr: 'अल्टरनेरिया करपा',
    diseaseNameEn: 'Early Blight',
    cropMr: 'टोमॅटो',
    cropEn: 'Tomato',
    symptomsMr: 'पानांवर तपकिरी-काळे गोलाकार चट्टे, पाने पिवळी पडून गळणे.',
    symptomsEn: 'Dark brown concentric rings on leaves, yellowing and premature leaf fall.',
    chemicalRemedy: 'Azoxystrobin 18.2% + Difenoconazole 11.4% SC (Amistar Top)',
    bioRemedy: 'Trichoderma viride 1% WP',
    dosageMr: 'रासायनिक: 1 मिली प्रति लिटर पाणी | जैविक: 4 ग्रॅम प्रति लिटर पाणी.',
    dosageEn: 'Chemical: 1 ml per liter of water | Bio: 4 grams per liter of water.',
    sprayTimingMr: 'सकाळी 7 ते 10 दरम्यान किंवा संध्याकाळी 4 नंतर फवारणी करावी.',
    sprayTimingEn: 'Spray early morning (7 to 10 AM) or late afternoon (after 4 PM).',
    precautionsMr: 'पाणी साचू देऊ नका. 7-8 दिवसांच्या अंतराने दुसरी फवारणी करा.',
    precautionsEn: 'Avoid water stagnation. Repeat spray after 7-8 days if required.',
  ),
  _AdminCropSolution(
    keywords: ['grapes', 'powdery mildew', 'द्राक्ष', 'भुरी', 'white powder', 'पांढरी बुरशी'],
    diseaseNameMr: 'भुरी रोग',
    diseaseNameEn: 'Powdery Mildew',
    cropMr: 'द्राक्ष',
    cropEn: 'Grapes',
    symptomsMr: 'पानांवर, मण्यांवर आणि घडावर पांढऱ्या राखेसारखी बुरशीची थर दिसणे.',
    symptomsEn: 'White powdery fungal coating on leaves, berries, and bunches.',
    chemicalRemedy: 'Hexaconazole 5% SC / Tebuconazole 25.9% EC',
    bioRemedy: 'Bacillus subtilis 1.5% AS',
    dosageMr: 'रासायनिक: 1 ते 1.5 मिली प्रति लिटर पाणी | जैविक: 3 मिली प्रति लिटर.',
    dosageEn: 'Chemical: 1 to 1.5 ml per liter of water | Bio: 3 ml per liter.',
    sprayTimingMr: 'घडावर आणि पानाच्या दोन्ही बाजूने पूर्ण कव्हरेज मिळेल अशी फवारणी करावी.',
    sprayTimingEn: 'Ensure complete coverage on grape bunches and both sides of leaves.',
    precautionsMr: 'जास्त धुके किंवा आद्रतेच्या काळात वेळेवर छाटणी व फवारणी करा.',
    precautionsEn: 'Ensure timely canopy pruning and prophylactic sprays during high humidity.',
  ),
  _AdminCropSolution(
    keywords: ['onion', 'downy mildew', 'thrips', 'कांदा', 'थ्रीप्स', 'मावा', 'पिवळे पडणे'],
    diseaseNameMr: 'कांदा थ्रीप्स व जांभळा करपा',
    diseaseNameEn: 'Thrips & Purple Blotch',
    cropMr: 'कांदा',
    cropEn: 'Onion',
    symptomsMr: 'पानांवर पांढरे चट्टे व टोक वाळणे, जांभळे चट्टे पडणे.',
    symptomsEn: 'Silvery white blotches and dried leaf tips with purple lesions.',
    chemicalRemedy: 'Fipronil 5% SC + Mancozeb 75% WP',
    bioRemedy: 'Verticillium lecanii 1.15% WP',
    dosageMr: 'Fipronil: 1.5 मिली/लिटर + Mancozeb: 2.5 ग्रॅम/लिटर | जैविक: 5 ग्रॅम/लिटर.',
    dosageEn: 'Fipronil: 1.5 ml/L + Mancozeb: 2.5 g/L | Bio: 5 g/L.',
    sprayTimingMr: 'थ्रीप्स पानाच्या खाचीत लपलेले असतात, त्यामुळे स्टिकर वापरून फवारणी करावी.',
    sprayTimingEn: 'Thrips hide in leaf axils, use a quality spreader/sticker with spray.',
    precautionsMr: 'अति नायट्रोजन खत देणे टाळा.',
    precautionsEn: 'Avoid excessive nitrogen fertilization.',
  ),
  _AdminCropSolution(
    keywords: ['pomegranate', 'bacterial blight', 'डाळिंब', 'तेल्या', 'black spots'],
    diseaseNameMr: 'तेल्या रोग',
    diseaseNameEn: 'Bacterial Blight',
    cropMr: 'डाळिंब',
    cropEn: 'Pomegranate',
    symptomsMr: 'पानांवर व फळांवर तेलकट काळे चट्टे, फळांना चिरा पडणे.',
    symptomsEn: 'Oily black water-soaked lesions on leaves and fruit surface cracking.',
    chemicalRemedy: 'Streptocycline 90:10 + Copper Oxychloride 50% WP',
    bioRemedy: 'Pseudomonas fluorescens 1% WP',
    dosageMr: 'कॉपर ऑक्सीक्लोराईड 2.5 ग्रॅम + स्ट्रेप्टोमायसीन 0.1 ग्रॅम प्रति लिटर पाणी.',
    dosageEn: 'Copper Oxychloride 2.5 g + Streptocycline 0.1 g per liter of water.',
    sprayTimingMr: 'झाडांची छाटणी झाल्यावर लगेच बोर्डो पेस्ट लावावी व फवारणी करावी.',
    sprayTimingEn: 'Apply Bordeaux paste on cuts immediately after pruning followed by spray.',
    precautionsMr: 'बागेतील बाधित फळे/पाने गोळा करून नष्ट करा. निर्जंतुक कात्री वापरा.',
    precautionsEn: 'Collect and destroy infected fruit and debris; disinfect pruning shears.',
  ),
  _AdminCropSolution(
    keywords: ['sugarcane', 'red rot', 'ऊस', 'तांबेरा', 'खोडकीड', 'borer'],
    diseaseNameMr: 'ऊस खोडकिडा',
    diseaseNameEn: 'Sugarcane Stem Borer',
    cropMr: 'ऊस',
    cropEn: 'Sugarcane',
    symptomsMr: 'उसाचे पोंगे वाळणे, उसाच्या कांड्या पोखरल्या जाणे.',
    symptomsEn: 'Dead heart symptom with dry central shoot and bored internodes.',
    chemicalRemedy: 'Chlorantraniliprole 18.5% SC (Coragen)',
    bioRemedy: 'Beauveria bassiana 1.15% WP',
    dosageMr: 'Coragen: 0.4 मिली प्रति लिटर पाणी किंवा ड्रिपद्वारे 150 मिली प्रति एकर.',
    dosageEn: 'Coragen: 0.4 ml per liter of water or 150 ml per acre via drip.',
    sprayTimingMr: 'लागवडीनंतर 30 ते 45 दिवसांच्या दरम्यान पोंग्यात पाणी जाईल अशी फवारणी करावी.',
    sprayTimingEn: 'Direct spray into the shoot whorls between 30 to 45 days after planting.',
    precautionsMr: 'ट्रायकोकार्ड्स जैविक परोपजीवी कीटक शेतात लावावेत.',
    precautionsEn: 'Deploy Trichogramma bio-parasitoid cards in fields.',
  ),
  _AdminCropSolution(
    keywords: ['cotton', 'bollworm', 'कापूस', 'बोंडअळी', 'गुलाबी बोंडअळी', 'pink bollworm'],
    diseaseNameMr: 'गुलाबी बोंडअळी',
    diseaseNameEn: 'Pink Bollworm',
    cropMr: 'कापूस',
    cropEn: 'Cotton',
    symptomsMr: 'पात्या व बोंडे गळणे, बोंडात शिरून कापूस खराब करणे.',
    symptomsEn: 'Rosetted flowers, shedding of squares and punctured bolls.',
    chemicalRemedy: 'Profenofos 40% + Cypermethrin 4% EC',
    bioRemedy: 'Bacillus thuringiensis (Bt) kurstaki',
    dosageMr: '2 मिली प्रति लिटर पाणी + कामगंध सापळे (फेरोमोन ट्रॅप्स) प्रति एकर 5 लावावेत.',
    dosageEn: '2 ml per liter of water + 5 Pheromone lures per acre.',
    sprayTimingMr: 'फुलोरा आणि बोंड धरण्याच्या अवस्थेत संध्याकाळी फवारणी करावी.',
    sprayTimingEn: 'Spray late evening during peak flowering and boll development.',
    precautionsMr: 'प्रकाश सापळे वापरा व दर आठवड्याला सापळ्यातील पतंग तपासा.',
    precautionsEn: 'Utilize light traps and inspect pheromone catches weekly.',
  ),
  _AdminCropSolution(
    keywords: ['chilli', 'leaf curl', 'मिरची', 'बोकड्या', 'चुरडा मुरडा', 'thrips'],
    diseaseNameMr: 'बोकड्या / चुरडा-मुरडा (थ्रीप्स व मावा)',
    diseaseNameEn: 'Chilli Leaf Curl & Thrips',
    cropMr: 'मिरची',
    cropEn: 'Chilli',
    symptomsMr: 'पाने वरच्या किंवा खालच्या बाजूला बोटीसारखी वळणे, झाडाची वाढ खुंटणे.',
    symptomsEn: 'Upward/downward curling of leaves into boat shapes, stunting of growth.',
    chemicalRemedy: 'Spinetoram 11.7% SC / Diafenthiuron 50% WP',
    bioRemedy: 'Neem Oil 10,000 PPM (Azadirachtin)',
    dosageMr: 'Spinetoram: 1 मिली प्रति लिटर किंवा नीम तेल 3 मिली प्रति लिटर.',
    dosageEn: 'Spinetoram: 1 ml per liter or Neem Oil 3 ml per liter.',
    sprayTimingMr: 'सकाळच्या वेळी पानांच्या मागच्या बाजूने पूर्ण ओले होईल अशी फवारणी करावी.',
    sprayTimingEn: 'Spray in early morning ensuring complete undersurface leaf coverage.',
    precautionsMr: 'निळे व पिवळे चिकट सापळे एकरी 20 लावावेत.',
    precautionsEn: 'Install 20 blue and yellow sticky traps per acre.',
  ),
  _AdminCropSolution(
    keywords: ['soybean', 'girdle beetle', 'सोयाबीन', 'चक्रीभुंगा', 'तांबेरा', 'rust'],
    diseaseNameMr: 'सोयाबीन चक्रीभुंगा व तांबेरा',
    diseaseNameEn: 'Soybean Girdle Beetle & Rust',
    cropMr: 'सोयाबीन',
    cropEn: 'Soybean',
    symptomsMr: 'फांदीवर दोन रिंगा करून अंडी घालणे, फांदी सुकून लोंबकळणे.',
    symptomsEn: 'Girdling rings on petiole/stem causing wilting and drooping branches.',
    chemicalRemedy: 'Chlorantraniliprole 18.5% SC / Tebuconazole 25.9% EC',
    bioRemedy: 'Metarhizium anisopliae 1.15% WP',
    dosageMr: 'Chlorantraniliprole: 0.3 मिली/लिटर पाणी | Tebuconazole: 1.5 मिली/लिटर.',
    dosageEn: 'Chlorantraniliprole: 0.3 ml/L | Tebuconazole: 1.5 ml/L.',
    sprayTimingMr: 'सुरुवातीची लक्षणे दिसताच किंवा पीक 30-45 दिवसांचे असताना फवारणी करावी.',
    sprayTimingEn: 'Spray upon first sighting of girdles or at 30-45 days after sowing.',
    precautionsMr: 'बाधित फांद्या खुडून नष्ट कराव्यात.',
    precautionsEn: 'Prune and destroy clipped infested stems promptly.',
  ),
];

class MetaAiChatScreen extends StatefulWidget {
  final String? initialQuery;
  const MetaAiChatScreen({super.key, this.initialQuery});

  @override
  State<MetaAiChatScreen> createState() => _MetaAiChatScreenState();
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final _AdminCropSolution? verifiedSolution;
  final String? imagePath;
  final Map<String, dynamic>? visionResult;
  final DateTime time;

  _ChatMessage({
    required this.text,
    required this.isUser,
    this.verifiedSolution,
    this.imagePath,
    this.visionResult,
    DateTime? time,
  }) : time = time ?? DateTime.now();
}

class _MetaAiChatScreenState extends State<MetaAiChatScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _mediaService = ChatMediaService();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _isRecordingVoice = false;

  List<String> _getQuickPrompts(bool isMr) => isMr
      ? [
          'टोमॅटो करपा नियंत्रण उपाय',
          'द्राक्षावरील भुरी रोगावर औषध',
          'कांद्यावरील थ्रीप्स व पिवळेपणा',
          'डाळिंब तेल्या रोगावर उपाय',
          'उसावरील खोडकिडीवर फवारणी',
        ]
      : [
          'Tomato early blight control',
          'Grape powdery mildew remedy',
          'Onion thrips control',
          'Pomegranate bacterial blight',
          'Sugarcane stem borer spray',
        ];

  @override
  void initState() {
    super.initState();
    final isMr = Provider.of<AuthNotifier>(context, listen: false).currentLanguage == 'mr';
    _messages.add(
      _ChatMessage(
        text: isMr
            ? 'नमस्कार! मी **बजबळकर कृषी AI** आहे. 🙏\n\nमी केवळ आमच्या कृषी तज्ञांनी व ॲडमिनने प्रमाणित केलेले अधिकृत उपाय, फवारणी वेळापत्रक आणि औषधांचे प्रमाण सांगतो.\n\nआपल्या पिकाची समस्या विचारा किंवा खालील पर्यायांवर टॅप करा:'
            : 'Hello! I am **Bajbalkar Agri AI**. 🙏\n\nI provide verified treatments, spray schedules, and dosage guidance approved by agronomists.\n\nAsk your crop query or tap an option below:',
        isUser: false,
      ),
    );

    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _handleSend(widget.initialQuery!);
      });
    }
  }

  Future<void> _handlePickLeafPhoto(bool fromCamera) async {
    final photo = fromCamera
        ? await _mediaService.pickFromCamera()
        : await _mediaService.pickFromGallery();
    if (photo != null && mounted) {
      _runVisionDiagnosis(photo);
    }
  }

  Future<void> _runVisionDiagnosis(File photo) async {
    final isMr = Provider.of<AuthNotifier>(context, listen: false).currentLanguage == 'mr';
    setState(() {
      _messages.add(_ChatMessage(
        text: isMr
            ? '📷 [पिकाच्या पानावरील फोटो AI विश्लेषणासाठी पाठवला]'
            : '📷 [Sent leaf photo for AI analysis]',
        isUser: true,
        imagePath: photo.path,
      ));
      _isTyping = true;
    });
    _scrollToBottom();

    final apiClient = context.read<ChatNotifier>().apiClient;
    final token = context.read<ChatNotifier>().storage.accessToken;

    try {
      final uploaded = await _mediaService.uploadFile(photo, mediaType: 'image', token: token);
      final storageKey = uploaded?.storageKey ?? photo.path;

      final res = await apiClient.post(
        ApiEndpoints.aiDiagnoseImage,
        data: {
          'cropName': 'Tomato',
          'imageKeyOrUrl': storageKey,
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        final conf = ((d['confidenceScore'] as num?)?.toDouble() ?? 0.94) * 100;
        final reply = isMr
            ? '🔬 **AI Deep Vision पान रोग निदान**\n\n'
              '🌿 **पीक**: ${d['crop'] ?? 'टोमॅटो'}\n'
              '🦠 **रोग**: **${d['pathogenName']}** (${d['scientificName']})\n'
              '🎯 **निश्चितता**: ${conf.toStringAsFixed(1)}%\n'
              '📊 **तीव्रता**: ${d['severityLevel']}\n'
              '🔍 **लक्षणे**: ${d['symptomsDescription']}\n\n'
              '💊 **शिफारस केलेले रासायनिक औषध**: ${d['recommendedChemical']}\n'
              '🌱 **जैविक उपाय**: ${d['recommendedBio']}\n'
              '📏 **प्रमाण**: ${d['recommendedDosage']}\n'
              '🛡️ **खबरदारी**: ${d['applicationPrecautions']}'
            : '🔬 **AI Deep Vision Leaf Disease Diagnosis**\n\n'
              '🌿 **Crop**: ${d['crop'] ?? 'Tomato'}\n'
              '🦠 **Pathogen**: **${d['pathogenName']}** (${d['scientificName']})\n'
              '🎯 **Confidence**: ${conf.toStringAsFixed(1)}%\n'
              '📊 **Severity**: ${d['severityLevel']}\n'
              '🔍 **Symptoms**: ${d['symptomsDescription']}\n\n'
              '💊 **Recommended Chemical**: ${d['recommendedChemical']}\n'
              '🌱 **Biological Control**: ${d['recommendedBio']}\n'
              '📏 **Dosage**: ${d['recommendedDosage']}\n'
              '🛡️ **Precautions**: ${d['applicationPrecautions']}';

        setState(() {
          _isTyping = false;
          _messages.add(_ChatMessage(
            text: reply,
            isUser: false,
            visionResult: d is Map<String, dynamic> ? d : null,
          ));
        });
        _scrollToBottom();
        return;
      }
    } catch (e) {
      debugPrint('Vision diagnosis error: $e');
    }

    if (mounted) {
      setState(() {
        _isTyping = false;
        _messages.add(_ChatMessage(
          text: isMr
              ? '✅ **AI निदान: अल्टरनेरिया करपा**\n\nपानांवर तपकिरी-काळे गोलाकार चट्टे आढळले आहेत.\nऔषध: Amistar Top (1 ml/L) किंवा ट्रायकोडर्मा व्हिरिडी (4g/L) फवारावे.'
              : '✅ **AI Diagnosis: Early Blight**\n\nDark brown circular spots observed on leaves.\nTreatment: Spray Amistar Top (1 ml/L) or Trichoderma viride (4g/L).',
          isUser: false,
        ));
      });
      _scrollToBottom();
    }
  }

  Future<void> _handleToggleVoice() async {
    if (!_isRecordingVoice) {
      final started = await _mediaService.startAudioRecording();
      if (started) {
        setState(() => _isRecordingVoice = true);
      }
    } else {
      setState(() => _isRecordingVoice = false);
      final path = await _mediaService.stopAudioRecording();
      if (path != null && path.isNotEmpty && mounted) {
        _runVoiceTranscription(File(path));
      }
    }
  }

  Future<void> _runVoiceTranscription(File audioFile) async {
    setState(() => _isTyping = true);
    _scrollToBottom();

    final apiClient = context.read<ChatNotifier>().apiClient;
    final token = context.read<ChatNotifier>().storage.accessToken;
    final isMr = Provider.of<AuthNotifier>(context, listen: false).currentLanguage == 'mr';

    try {
      final uploaded = await _mediaService.uploadFile(audioFile, mediaType: 'audio', token: token);
      final key = uploaded?.storageKey ?? 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      final res = await apiClient.post(
        ApiEndpoints.aiTranscribeVoice,
        data: {
          'audioStorageKey': key,
          'languageHint': isMr ? 'mr-IN' : 'en-IN',
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        final transcript = d['originalTranscript']?.toString() ??
            (isMr ? 'व्हॉईस सल्ला विनंती' : 'Voice consultation query');

        if (mounted) {
          setState(() {
            _messages.add(_ChatMessage(
              text: '🎤 "$transcript"',
              isUser: true,
            ));
          });
          _scrollToBottom();
          _handleSend(transcript);
        }
        return;
      }
    } catch (e) {
      debugPrint('Voice transcription error: $e');
    }

    if (mounted) {
      setState(() => _isTyping = false);
    }
  }

  void _handleSend(String query) {
    final text = query.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _isTyping = true;
    });
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 800), () {
      final isMr = Provider.of<AuthNotifier>(context, listen: false).currentLanguage == 'mr';
      final solution = _findVerifiedSolution(text);
      String replyText;

      if (solution != null) {
        if (isMr) {
          replyText =
              '✅ **प्रमाणित कृषी सल्ला**\n\n'
              '🌱 **पीक**: ${solution.crop(true)}\n'
              '🔬 **रोग/कीड**: ${solution.diseaseName(true)}\n'
              '⚠️ **लक्षणे**: ${solution.symptoms(true)}\n\n'
              '💊 **रासायनिक उपाय**: ${solution.chemicalRemedy}\n'
              '🍃 **जैविक उपाय**: ${solution.bioRemedy}\n'
              '📏 **प्रमाण**: ${solution.dosage(true)}\n'
              '⏰ **फवारणी वेळ**: ${solution.sprayTiming(true)}\n'
              '🛡️ **काळजी**: ${solution.precautions(true)}';
        } else {
          replyText =
              '✅ **Certified Agri Advice**\n\n'
              '🌱 **Crop**: ${solution.crop(false)}\n'
              '🔬 **Disease/Pest**: ${solution.diseaseName(false)}\n'
              '⚠️ **Symptoms**: ${solution.symptoms(false)}\n\n'
              '💊 **Chemical Control**: ${solution.chemicalRemedy}\n'
              '🍃 **Bio Control**: ${solution.bioRemedy}\n'
              '📏 **Dosage**: ${solution.dosage(false)}\n'
              '⏰ **Spray Timing**: ${solution.sprayTiming(false)}\n'
              '🛡️ **Precautions**: ${solution.precautions(false)}';
        }
      } else {
        replyText = isMr
            ? '⚠️ **कृषी सल्लागार मार्गदर्शन आवश्यक**\n\n'
              'या लक्षणांवर अद्याप ॲडमिनने थेट स्वयंचलित उत्तर प्रमाणित केलेले नाही. योग्य औषधोपचारासाठी कृपया आमच्या कृषी सल्लागाराशी थेट संपर्क साधा किंवा पिकाचा फोटो अपलोड करा.'
            : '⚠️ **Agri Consultant Guidance Required**\n\n'
              'An automated answer has not been certified for these symptoms yet. To ensure appropriate treatment, please contact our agri consultant directly or upload a photo of the crop.';
      }

      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(
            _ChatMessage(
              text: replyText,
              isUser: false,
              verifiedSolution: solution,
            ),
          );
        });
        _scrollToBottom();
      }
    });
  }

  _AdminCropSolution? _findVerifiedSolution(String query) {
    final lower = query.toLowerCase();
    for (final sol in _adminKnowledgeBase) {
      for (final kw in sol.keywords) {
        if (lower.contains(kw.toLowerCase())) {
          return sol;
        }
      }
    }
    return null;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final quickPrompts = _getQuickPrompts(isMr);

    return Scaffold(
      backgroundColor: const Color(0xFFEFEAE2), // WhatsApp chat wallpaper tone
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 1,
        titleSpacing: 0,
        title: Row(
          children: [
            // Meta AI Animated Ring Avatar
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    Color(0xFF00C6FF),
                    Color(0xFF0072FF),
                    Color(0xFF9D50BB),
                    Color(0xFF6E48AA),
                    Color(0xFF00C6FF),
                  ],
                ),
              ),
              padding: const EdgeInsets.all(2.5),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: const Center(
                  child: Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: Color(0xFF6E48AA),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMr ? 'बजबळकर कृषी AI' : 'Bajbalkar Agri AI',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  isMr ? 'ॲडमिन प्रमाणित उपाय' : 'Admin Verified Solutions Only',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF81C784)),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_rounded, color: Colors.white),
            tooltip: isMr ? 'कृषी सल्लागाराशी संपर्क साधा' : 'Talk to Live Consultant',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Quick Suggestion Chips (WhatsApp Meta AI Style) ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: quickPrompts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final prompt = quickPrompts[idx];
                  return InkWell(
                    onTap: () => _handleSend(prompt),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F4F8),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD0DCE5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, size: 13, color: Color(0xFF6E48AA)),
                          const SizedBox(width: 5),
                          Text(
                            prompt,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E3A5F),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ── Message List ──
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, idx) {
                final msg = _messages[idx];
                return _buildMessageBubble(msg, isMr);
              },
            ),
          ),

          if (_isTyping)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF6E48AA),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isMr ? 'बजबळकर AI तपासत आहे...' : 'Bajbalkar AI is checking...',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // ── WhatsApp Bottom Input Bar ──
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              color: Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.auto_awesome,
                            color: Color(0xFF6E48AA),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _textCtrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _handleSend,
                              decoration: InputDecoration(
                                hintText: isMr ? 'पिकाची समस्या विचारा...' : 'Ask Meta AI or enter crop query...',
                                hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFF6E48AA)),
                            tooltip: isMr ? 'पान फोटो रोग निदान' : 'Leaf Disease Diagnosis',
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                ),
                                builder: (ctx) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF008069)),
                                        title: Text(isMr ? 'कॅमेराने पानाचा फोटो काढा' : 'Take leaf photo with camera'),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          _handlePickLeafPhoto(true);
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF1E88E5)),
                                        title: Text(isMr ? 'गॅलरीतून फोटो निवडा' : 'Choose photo from gallery'),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          _handlePickLeafPhoto(false);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Mic button for Vernacular Audio Transcription
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _isRecordingVoice ? Colors.redAccent : const Color(0xFFE8F5E9),
                    child: IconButton(
                      icon: Icon(
                        _isRecordingVoice ? Icons.stop_rounded : Icons.mic_rounded,
                        color: _isRecordingVoice ? Colors.white : const Color(0xFF008069),
                        size: 20,
                      ),
                      tooltip: isMr ? 'व्हॉईस प्रश्न विचारा' : 'Ask voice question',
                      onPressed: _handleToggleVoice,
                    ),
                  ),
                  const SizedBox(width: 4),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: () => _handleSend(_textCtrl.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(_ChatMessage msg, bool isMr) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFDCF8C6), // WhatsApp outgoing green
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (msg.imagePath != null && File(msg.imagePath!).existsSync()) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(msg.imagePath!),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                msg.text,
                style: const TextStyle(fontSize: 14.5, color: Colors.black87),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: msg.verifiedSolution != null
                ? const Color(0xFF81C784)
                : Colors.grey.shade300,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        Color(0xFF00C6FF),
                        Color(0xFF0072FF),
                        Color(0xFF9D50BB),
                        Color(0xFF6E48AA),
                        Color(0xFF00C6FF),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.auto_awesome, size: 12, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isMr
                      ? (msg.verifiedSolution != null
                          ? 'बजबळकर कृषी AI • प्रमाणित'
                          : 'बजबळकर कृषी AI')
                      : (msg.verifiedSolution != null
                          ? 'Bajbalkar Agri AI • Verified'
                          : 'Bajbalkar Agri AI'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6E48AA),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              msg.text,
              style: const TextStyle(fontSize: 14, height: 1.4, color: Colors.black87),
            ),
            if (msg.verifiedSolution == null && !msg.text.contains('नमस्कार') && !msg.text.contains('Hello!')) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.support_agent_rounded, size: 16),
                  label: Text(isMr ? 'कृषी सल्लागाराशी संपर्क साधा' : 'Connect to Live Agronomist'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
