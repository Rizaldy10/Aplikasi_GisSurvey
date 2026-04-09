import 'dart:io'; // Tambahkan ini
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p; // Tambahkan package path
import 'package:path_provider/path_provider.dart'; // Tambahkan ini
import '../data/models/point_model.dart';
import '../data/services/database_service.dart';
import '../data/services/export_service.dart';

class SurveyProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final ExportService _exportService = ExportService();

  List<PointModel> _allPoints = [];
  List<PointModel> get allPoints => _allPoints;

  Future<void> fetchPoints() async {
    _allPoints = await _dbService.getAllPoints();
    notifyListeners();
  }

  Future<void> savePoint({
    required double lat,
    required double long,
    required double alt,
    required String name,
    required String category,
    String? imagePath,
  }) async {
    try {
      String? finalPath;

      // --- PROSES PEMINDAHAN FOTO KE FOLDER PERMANEN ---
      if (imagePath != null && imagePath.isNotEmpty) {
        final Directory appDir = await getApplicationDocumentsDirectory();
        final String fileName = p.basename(imagePath);
        final File tempImage = File(imagePath);

        // Salin foto ke folder dokumen agar tidak hilang saat cache dihapus
        final File savedImage = await tempImage.copy(
          '${appDir.path}/$fileName',
        );
        finalPath = savedImage.path;
      }

      final newPoint = PointModel(
        id: const Uuid().v4(),
        latitude: lat,
        longitude: long,
        altitude: alt,
        name: name,
        category: category,
        timestamp: DateTime.now(),
        imagePath: finalPath, // Gunakan path yang sudah permanen
      );

      await _dbService.insertPoint(newPoint);
      await fetchPoints();
      print("Data Berhasil Disimpan di folder permanen, Rzy!");
    } catch (e) {
      print("Gagal Simpan Data: $e");
      rethrow;
    }
  }

  Future<void> deletePoint(String id) async {
    // Opsional: Hapus file foto dari memori HP saat data dihapus dari DB
    try {
      final point = _allPoints.firstWhere((element) => element.id == id);
      if (point.imagePath != null) {
        final file = File(point.imagePath!);
        if (await file.exists()) await file.delete();
      }
    } catch (e) {
      print("File foto tidak ditemukan atau sudah terhapus.");
    }

    await _dbService.deletePoint(id);
    await fetchPoints();
  }

  // Untuk Share ke WA/Email
  Future<void> exportData() async {
    if (_allPoints.isEmpty) return;
    await _exportService.exportToCsv(_allPoints);
  }

  // Untuk Simpan ke Memori Internal (Download)
  // Di dalam class SurveyProvider
  Future<void> exportKeDownload() async {
    if (_allPoints.isEmpty) {
      print("Data kosong, tidak ada yang di-export, Rzy!");
      return;
    }

    try {
      // Memanggil fungsi exportDataToFolder yang ada di ExportService
      await _exportService.exportDataToFolder(_allPoints);
      notifyListeners();
    } catch (e) {
      print("Error di Provider: $e");
      rethrow;
    }
  }

  // Di dalam class SurveyProvider
  Future<void> fetchAllPoints() async {
    // Misalkan _dbService adalah instance DatabaseService/Helper Rzy
    final data = await _dbService.getAllPoints();

    // Masukkan ke list yang diobservasi oleh Consumer
    _allPoints = data;

    // Beritahu semua UI (Map & List) untuk menggambar ulang
    notifyListeners();
  }

  // Tambahkan juga fungsi update-nya di sini
  Future<void> updateExistingPoint(PointModel point) async {
    await _dbService.updatePoint(point);
    await fetchAllPoints(); // Panggil fungsi di atas untuk refresh data
  }
}
