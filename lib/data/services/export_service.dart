import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p; // Digunakan untuk p.basename
import '../models/point_model.dart';

class ExportService {
  /// FUNGSI 1: Export dan langsung Share (Ke WA, Email, dll)
  Future<void> exportToCsv(List<PointModel> points) async {
    try {
      // 1. Simpan di Documents (bukan Temp) agar lebih stabil
      final directory = await getApplicationDocumentsDirectory();
      final String csvPath =
          '${directory.path}/survey_data_${DateTime.now().millisecondsSinceEpoch}.csv';
      final File csvFile = File(csvPath);

      // 2. Isi data manual agar tidak ada error dari library external
      String csvContent = "ID,Nama,Kategori,Lat,Long,Alt,Waktu,Foto\n";
      List<XFile> shareFiles = [];

      for (var pt in points) {
        String photoName = "no_image.jpg";
        if (pt.imagePath != null && pt.imagePath!.isNotEmpty) {
          File img = File(pt.imagePath!);
          if (await img.exists()) {
            photoName = p.basename(pt.imagePath!);
            shareFiles.add(XFile(img.path));
          }
        }
        csvContent +=
            "${pt.id},${pt.name},${pt.category},${pt.latitude},${pt.longitude},${pt.altitude},${pt.timestamp},$photoName\n";
      }

      // 3. Tulis file dan pastikan sistem sudah selesai menulis (flush)
      await csvFile.writeAsString(csvContent, flush: true);

      // 4. Masukkan file CSV ke list paling depan
      shareFiles.insert(0, XFile(csvFile.path));

      // 5. Eksekusi SHARE tanpa teks tambahan dulu (untuk memastikan file masuk)
      if (shareFiles.isNotEmpty) {
        await Share.shareXFiles(shareFiles, subject: 'Hasil Survey TechnoGIS');
      }
    } catch (e) {
      print("Export Error: $e");
    }
  }

  /// FUNGSI 2: Export dan simpan ke Folder Download HP (Offline)
  Future<void> exportDataToFolder(List<PointModel> points) async {
    try {
      // 1. Gunakan path yang lebih universal untuk Android
      final String pathFolder = '/storage/emulated/0/Download/TechnoGIS_Export';
      final directory = Directory(pathFolder);

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      List<List<dynamic>> rows = [];
      rows.add([
        "ID",
        "Nama",
        "Kategori",
        "Lat",
        "Long",
        "Alt",
        "Waktu",
        "Foto",
      ]);

      for (var pt in points) {
        String photoName = "no_image.jpg";
        if (pt.imagePath != null && pt.imagePath!.isNotEmpty) {
          File sourceFile = File(pt.imagePath!);
          if (await sourceFile.exists()) {
            photoName = p.basename(pt.imagePath!);
            // Copy foto ke folder export
            await sourceFile.copy('${directory.path}/$photoName');
          }
        }
        rows.add([
          pt.id,
          pt.name,
          pt.category,
          pt.latitude,
          pt.longitude,
          pt.altitude,
          pt.timestamp.toString(),
          photoName,
        ]);
      }

      // 2. Gunakan ListToCsvConverter
      String csvData = const ListToCsvConverter().convert(rows);
      final String fileName =
          'hasil_survey_${DateTime.now().millisecondsSinceEpoch}.csv';
      final File csvFile = File('${directory.path}/$fileName');

      await csvFile.writeAsString(csvData);

      print("Berhasil! File tersimpan di: ${csvFile.path}");
    } catch (e) {
      print("Gagal total: $e");
      rethrow;
    }
  }
}
