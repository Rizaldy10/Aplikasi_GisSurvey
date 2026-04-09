import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/survey_provider.dart';
import 'package:intl/intl.dart';

class SurveyListScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Daftar Hasil Survey",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF003200),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Consumer<SurveyProvider>(
        builder: (context, provider, child) {
          if (provider.allPoints.isEmpty) {
            return const Center(child: Text("Belum ada data yang diambil."));
          }

          return ListView.builder(
            itemCount: provider.allPoints.length,
            itemBuilder: (context, index) {
              final point = provider.allPoints[index];

              // Membungkus Card dengan Dismissible untuk fitur hapus geser
              return Dismissible(
                key: Key(point.id), // Kunci unik wajib ada
                direction:
                    DismissDirection.endToStart, // Geser dari kanan ke kiri
                onDismissed: (direction) {
                  // Panggil fungsi hapus di provider
                  provider.deletePoint(point.id);

                  // Beri notifikasi singkat di bawah layar
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Titik '${point.name}' telah dihapus"),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                },
                // Background merah yang muncul saat digeser
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  elevation: 2,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange[800],
                      child: const Icon(Icons.location_on, color: Colors.white),
                    ),
                    title: Text(
                      point.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Kategori: ${point.category}"),
                        Text(
                          "Coord: ${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}",
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          DateFormat(
                            'dd MMM yyyy, HH:mm',
                          ).format(point.timestamp),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      // Navigasi balik ke MapScreen dan pindahkan kamera
                      // Kita asumsikan MapScreen punya controller yang bisa diakses
                      Navigator.pop(context, point);
                    },
                    isThreeLine: true,
                    // Tambahan: Tekan lama untuk melihat detail (opsional)
                    onLongPress: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Geser ke kiri untuk menghapus data ini.",
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
