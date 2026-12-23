import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../constants/api_endpoints.dart';

class MediaUploadResponse {
  final String storageKey;
  final String url;
  final String fileName;
  final String mimeType;
  final int size;
  final String? thumbnailUrl;

  MediaUploadResponse({
    required this.storageKey,
    required this.url,
    required this.fileName,
    required this.mimeType,
    required this.size,
    this.thumbnailUrl,
  });

  factory MediaUploadResponse.fromJson(Map<String, dynamic> json) {
    return MediaUploadResponse(
      storageKey: json['storageKey']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      mimeType: json['mimeType']?.toString() ?? 'application/octet-stream',
      size: (json['size'] as num?)?.toInt() ?? 0,
      thumbnailUrl: json['thumbnailUrl']?.toString(),
    );
  }
}

/// Service that handles real media picking and MinIO uploads for chat attachments.
/// Supports camera, gallery, audio recording, documents (up to 2GB), and GPS location.
class ChatMediaService {
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(minutes: 5), // Support large video/documents
  ));

  // ── Media Upload Pipeline (MinIO Streaming) ─────────────────────────
  Future<MediaUploadResponse?> uploadFile(
    File file, {
    required String mediaType,
    String? token,
  }) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });

      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.post(
        ApiEndpoints.mediaDirectUpload,
        data: formData,
        options: options,
      );

      if (response.statusCode == 200 && response.data != null) {
        return MediaUploadResponse.fromJson(response.data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Media upload error: $e');
    }
    return null;
  }

  // ── Audio Recording ────────────────────────────────────────────────
  Future<bool> startAudioRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        final path = '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
          path: path,
        );
        return true;
      }
    } catch (e) {
      debugPrint('Error starting audio recording: $e');
    }
    return false;
  }

  Future<String?> stopAudioRecording() async {
    try {
      final path = await _audioRecorder.stop();
      return path;
    } catch (e) {
      debugPrint('Error stopping audio recording: $e');
    }
    return null;
  }

  // ── Camera ─────────────────────────────────────────────────────────
  Future<File?> pickFromCamera() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );
      if (photo != null) return File(photo.path);
    } catch (e) {
      debugPrint('Camera error: $e');
    }
    return null;
  }

  // ── Gallery ────────────────────────────────────────────────────────
  Future<File?> pickFromGallery() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (photo != null) return File(photo.path);
    } catch (e) {
      debugPrint('Gallery error: $e');
    }
    return null;
  }

  Future<File?> pickVideoFromGallery({Duration maxDuration = const Duration(seconds: 30)}) async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: maxDuration,
      );
      if (video != null) return File(video.path);
    } catch (e) {
      debugPrint('Video pick error: $e');
    }
    return null;
  }

  /// WhatsApp-standard camera video recording (capped at 30 seconds for status)
  Future<File?> recordVideoFromCamera({Duration maxDuration = const Duration(seconds: 30)}) async {
    try {
      final XFile? video = await _imagePicker.pickVideo(
        source: ImageSource.camera,
        maxDuration: maxDuration,
      );
      if (video != null) return File(video.path);
    } catch (e) {
      debugPrint('Camera video record error: $e');
    }
    return null;
  }

  /// Choose either photo or video from gallery (WhatsApp style)
  Future<File?> pickMediaFromGallery() async {
    try {
      final XFile? media = await _imagePicker.pickMedia();
      if (media != null) return File(media.path);
    } catch (e) {
      debugPrint('Media pick error: $e');
    }
    return null;
  }

  /// Helper to check if file is a video by extension
  static bool isVideoFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.3gp') ||
        lower.endsWith('.webm');
  }

  // ── Document (up to 2GB supported) ─────────────────────────────────
  Future<PlatformFile?> pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: false,
        withReadStream: true,
      );
      if (result != null && result.files.isNotEmpty) {
        return result.files.first;
      }
    } catch (e) {
      debugPrint('Document pick error: $e');
    }
    return null;
  }

  // ── Location (real GPS) ────────────────────────────────────────────
  Future<({double lat, double lng, String address})?> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return (
        lat: pos.latitude,
        lng: pos.longitude,
        address: 'GPS Location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})',
      );
    } catch (e) {
      debugPrint('Location error: $e');
    }
    return null;
  }

  // ── File size formatting ────────────────────────────────────────────
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)}GB';
  }
}
