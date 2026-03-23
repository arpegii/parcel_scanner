import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:parcel_scanner/models/rider.dart';
import 'package:parcel_scanner/models/parcel.dart';
import 'package:parcel_scanner/utils/constants.dart';
import 'package:qr_flutter/qr_flutter.dart';

class SupabaseService {
  static final _supabase = Supabase.instance.client;

  // ─── AUTH ────────────────────────────────────────────────────

  static Future<AuthResponse> signIn(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response;
    } catch (e) {
      print('LOGIN ERROR: $e');
      rethrow;
    }
  }

  static Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  static User? get currentUser => _supabase.auth.currentUser;
  static bool get isLoggedIn => currentUser != null;

  // ─── RIDERS ─────────────────────────────────────────────────

  static Future<List<Rider>> getActiveRiders() async {
    try {
      final data = await _supabase
          .from('users')
          .select(
              'user_id, fname, mname, lname, username, pnumber, status, profile_url')
          .eq('status', AppConstants.statusActive)
          .order('fname');

      return (data as List)
          .map((r) => Rider.fromMap(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch riders: $e');
    }
  }

  // ─── PARCELS ─────────────────────────────────────────────────

  static Future<Map<int, Parcel>> validateParcelIds(List<int> ids) async {
    try {
      final data = await _supabase
          .from('parcels')
          .select(
              'parcel_id, assigned_rider_id, recipient_name, address, status')
          .inFilter('parcel_id', ids);

      final Map<int, Parcel> result = {};
      for (final row in data as List) {
        final parcel = Parcel.fromMap(row as Map<String, dynamic>);
        result[parcel.parcelId] = parcel;
      }
      return result;
    } catch (e) {
      throw Exception('Failed to validate parcels: $e');
    }
  }

  // ─── QR IMAGE GENERATION & UPLOAD ───────────────────────────

  static Future<String?> generateAndUploadQrImage(int parcelId) async {
    try {
      // Validate QR data
      final qrValidationResult = QrValidator.validate(
        data: parcelId.toString(),
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
      );

      if (qrValidationResult.status != QrValidationStatus.valid) {
        debugPrint('QR validation failed for parcel $parcelId');
        return null;
      }

      final qrCode = qrValidationResult.qrCode!;

      // gapless: false keeps the quiet zone (white border) that QR codes need
      final painter = QrPainter.withQr(
        qr: qrCode,
        color: const Color(0xFF000000),
        emptyColor: const Color(0xFFFFFFFF),
        gapless: false,
      );

      // Large padding so nothing gets cropped
      const qrSize = 260.0;
      const padding = 40.0;
      const totalSize = qrSize + (padding * 2); // 340 x 340

      final picRecorder = ui.PictureRecorder();
      final canvas = Canvas(picRecorder);

      // Fill entire canvas with white first
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, totalSize, totalSize),
        Paint()..color = const Color(0xFFFFFFFF),
      );

      // Draw QR centered with padding on all sides
      canvas.translate(padding, padding);
      painter.paint(canvas, const Size(qrSize, qrSize));

      final picture = picRecorder.endRecording();
      final img = await picture.toImage(totalSize.toInt(), totalSize.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        debugPrint('byteData is null for parcel $parcelId');
        return null;
      }

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      debugPrint(
          'QR image size: ${pngBytes.length} bytes for parcel $parcelId');

      // Upload to Supabase Storage
      final fileName = 'qr_parcel_$parcelId.png';
      final storagePath = 'parcels/$fileName';

      await _supabase.storage.from('qr-images').uploadBinary(
            storagePath,
            pngBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/png',
            ),
          );

      // Get and return public URL
      final publicUrl =
          _supabase.storage.from('qr-images').getPublicUrl(storagePath);

      debugPrint('QR uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      debugPrint('Failed to generate/upload QR for parcel $parcelId: $e');
      return null;
    }
  }

  // ─── ASSIGN PARCELS ──────────────────────────────────────────

  static Future<AssignResult> assignParcelsToRider({
    required List<int> parcelIds,
    required String riderId,
    void Function(int uploaded, int total)? onProgress,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      final found = await validateParcelIds(parcelIds);

      final notFound = parcelIds.where((id) => !found.containsKey(id)).toList();

      final alreadyAssigned = found.values
          .where((p) => p.isAlreadyAssigned)
          .map((p) => p.parcelId)
          .toList();

      final toAssign = found.values
          .where((p) => !p.isAlreadyAssigned)
          .map((p) => p.parcelId)
          .toList();

      if (toAssign.isNotEmpty) {
        int uploaded = 0;
        for (final parcelId in toAssign) {
          // Generate QR image and upload to storage
          final qrImageUrl = await generateAndUploadQrImage(parcelId);

          // Update parcel with rider assignment + QR image URL
          await _supabase.from('parcels').update({
            'assigned_rider_id': riderId,
            'updated_at': now,
            if (qrImageUrl != null) 'qr_image_url': qrImageUrl,
          }).eq('parcel_id', parcelId);

          uploaded++;
          onProgress?.call(uploaded, toAssign.length);
        }
      }

      return AssignResult(
        assigned: toAssign.length,
        alreadyAssigned: alreadyAssigned,
        notFound: notFound,
      );
    } catch (e) {
      throw Exception('Failed to assign parcels: $e');
    }
  }
}

class AssignResult {
  final int assigned;
  final List<int> alreadyAssigned;
  final List<int> notFound;

  const AssignResult({
    required this.assigned,
    required this.alreadyAssigned,
    required this.notFound,
  });

  bool get hasWarnings => alreadyAssigned.isNotEmpty || notFound.isNotEmpty;
  int get totalScanned => assigned + alreadyAssigned.length + notFound.length;
}
