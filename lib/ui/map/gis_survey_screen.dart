import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gissurvey/data/models/point_model.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../providers/survey_provider.dart';
import 'survey_list_screen.dart';
import 'dart:math';

class GisSurveyScreen extends StatefulWidget {
  @override
  _GisSurveyScreenState createState() => _GisSurveyScreenState();
}

class _GisSurveyScreenState extends State<GisSurveyScreen> {
  LatLng currentCenter = LatLng(-7.78234, 110.37213);
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  bool isSatelliteMode = false;
  bool isMeasureMode = false;
  List<LatLng> measurePoints = [];
  LatLng? searchMarker;

  // Fitur Foto
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  // --- FITUR SEARCH (GEOCODING) ---
  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;

    // Tampilkan loading sebentar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Mencari lokasi..."),
        duration: Duration(seconds: 1),
      ),
    );

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$query'
      '&format=json&limit=1&addressdetails=1'
      '&viewbox=${currentCenter.longitude - 0.1},${currentCenter.latitude + 0.1},${currentCenter.longitude + 0.1},${currentCenter.latitude - 0.1}',
    );

    try {
      final response = await http.get(
        url,
        headers: {'User-Agent': 'TechnoGIS_App'},
      );
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          double lat = double.parse(data[0]['lat']);
          double lon = double.parse(data[0]['lon']);
          LatLng newPos = LatLng(lat, lon);

          setState(() {
            currentCenter = newPos;
            searchMarker = newPos; // Simpan posisi untuk marker sementara
          });

          // Pindahkan peta dengan zoom lebih dalam (18.0) agar lebih akurat secara visual
          _mapController.move(newPos, 18.0);
          FocusScope.of(context).unfocus(); // Tutup keyboard
        } else {
          _showError("Lokasi tidak ditemukan, Rzy.");
        }
      }
    } catch (e) {
      _showError("Koneksi gagal: $e");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // --- LOGIKA WARNA MARKER ---
  Color _getMarkerColor(String category) {
    switch (category) {
      case "Tiang Listrik":
        return Colors.red;
      case "Pipa Air":
        return Colors.blue;
      case "Batas Lahan":
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  // --- GPS ---
  Future<void> _getCurrentLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    Position position = await Geolocator.getCurrentPosition();
    LatLng myLoc = LatLng(position.latitude, position.longitude);
    _mapController.move(myLoc, 18.0);
    setState(() => currentCenter = myLoc);
  }

  // --- PENGUKURAN ---
  double _calculateDistance(List<LatLng> points) {
    double totalDistance = 0;
    const distanceCalc = Distance();
    for (int i = 0; i < points.length - 1; i++) {
      totalDistance += distanceCalc.as(
        LengthUnit.Meter,
        points[i],
        points[i + 1],
      );
    }
    return totalDistance;
  }

  double _calculateArea(List<LatLng> points) {
    if (points.length < 3) return 0.0;
    double area = 0.0;
    const double radiusPoli = 6378137.0;
    for (int i = 0; i < points.length; i++) {
      double lat1 = points[i].latitude * (pi / 180);
      double lon1 = points[i].longitude * (pi / 180);
      double lat2 = points[(i + 1) % points.length].latitude * (pi / 180);
      double lon2 = points[(i + 1) % points.length].longitude * (pi / 180);
      area += (lon2 - lon1) * (2 + sin(lat1) + sin(lat2));
    }
    area = area * radiusPoli * radiusPoli / 2.0;
    return area.abs();
  }

  // --- FORM ATRIBUT DENGAN FOTO ---
  void _showAttributeForm(BuildContext context) {
    final TextEditingController nameController = TextEditingController();
    String selectedCategory = "Batas Lahan";
    _imageFile = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Data Atribut & Foto",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),

              // Preview Foto
              GestureDetector(
                onTap: () async {
                  final XFile? photo = await _picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 50,
                  );
                  if (photo != null)
                    setModalState(() => _imageFile = File(photo.path));
                },
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: _imageFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(_imageFile!, fit: BoxFit.cover),
                        )
                      : const Icon(
                          Icons.camera_alt,
                          size: 40,
                          color: Colors.grey,
                        ),
                ),
              ),

              const SizedBox(height: 15),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Nama Objek",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                items: ["Batas Lahan", "Tiang Listrik", "Pipa Air"]
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
                onChanged: (v) => selectedCategory = v!,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final provider = Provider.of<SurveyProvider>(
                    context,
                    listen: false,
                  );

                  // Pastikan ada await di sini
                  await provider.savePoint(
                    lat: currentCenter.latitude,
                    long: currentCenter.longitude,
                    alt: 115.2,
                    name: nameController.text,
                    category: selectedCategory,
                    imagePath: _imageFile?.path,
                  );

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Berhasil disimpan!")),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A237E),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text(
                  "SIMPAN KE DATABASE",
                  style: TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final provider = Provider.of<SurveyProvider>(context, listen: false);
        return AlertDialog(
          title: const Text("Export Data Techno GIS"),
          content: const Text("Pilih metode export yang diinginkan:"),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          actions: [
            // Opsi 1: Share Langsung
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await provider.exportData(); // Fungsi Share CSV + Foto
              },
              icon: const Icon(Icons.share, color: Colors.blue),
              label: const Text("Kirim (WA/Email)"),
            ),
            // Opsi 2: Simpan ke Folder Download
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(context);

                // Minta izin storage khusus Android 10+
                if (await Permission.manageExternalStorage
                        .request()
                        .isGranted ||
                    await Permission.storage.request().isGranted) {
                  try {
                    await provider.exportKeDownload();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Berhasil! Tersimpan di Download/TechnoGIS_Export",
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    _showError("Gagal menyimpan: $e");
                  }
                } else {
                  _showError("Izin penyimpanan ditolak, Rzy.");
                }
              },
              icon: const Icon(Icons.folder, color: Colors.orange),
              label: const Text("Simpan ke HP"),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog(PointModel point) {
    TextEditingController nameController = TextEditingController(
      text: point.name,
    );
    String selectedCategory = point.category;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Update Data ${point.name}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Nama Titik"),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              items: [
                "Batas Lahan",
                "Tiang Listrik",
                "Pipa Air",
              ].map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
              onChanged: (v) => selectedCategory = v!,
              decoration: const InputDecoration(labelText: "Kategori"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () async {
              // Gunakan copyWith agar data koordinat & foto tidak hilang
              PointModel updatedPoint = point.copyWith(
                name: nameController.text,
                category: selectedCategory,
              );

              // PANGGIL PROVIDER (Bukan DatabaseHelper)
              final provider = Provider.of<SurveyProvider>(
                context,
                listen: false,
              );

              // Pastikan di SurveyProvider kamu sudah membuat fungsi updatePoint
              await provider.updateExistingPoint(updatedPoint);

              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Data berhasil diperbarui!")),
                );
              }
            },
            child: const Text("Simpan Perubahan"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(context),
      body: Stack(
        children: [
          _buildMapView(),
          _buildCrosshair(),
          _buildSearchbar(),
          _buildGNSSStatus(),
          if (isMeasureMode && measurePoints.length > 1) _buildMeasureOverlay(),
          _buildBottomPanel(),
          _buildSideToolbar(),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    return Consumer<SurveyProvider>(
      builder: (context, provider, child) {
        return FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: currentCenter,
            initialZoom: 15.0,
            onTap: (tapPos, point) {
              if (isMeasureMode) setState(() => measurePoints.add(point));
            },
            onPositionChanged: (position, hasGesture) {
              setState(() {
                currentCenter = position.center;
              });
            },
          ),
          children: [
            TileLayer(
              urlTemplate: isSatelliteMode
                  ? 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',

              userAgentPackageName: 'com.technogis.gissurvey',
            ),
            if (isMeasureMode && measurePoints.length >= 3)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: measurePoints,
                    color: Colors.orange.withOpacity(0.3),
                    borderColor: Colors.orange,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            PolylineLayer(
              polylines: [
                if (isMeasureMode && measurePoints.isNotEmpty)
                  Polyline(
                    points: measurePoints,
                    color: Colors.orange,
                    strokeWidth: 3,
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                // Marker data survey yang sudah ada
                ...provider.allPoints.map(
                  (point) => Marker(
                    point: LatLng(point.latitude, point.longitude),
                    child: Icon(
                      Icons.location_on,
                      color: _getMarkerColor(point.category),
                      size: 30,
                    ),
                  ),
                ),

                // --- TAMBAHKAN INI: Marker Hasil Search ---
                if (searchMarker != null)
                  Marker(
                    point: searchMarker!,
                    width: 25,
                    height: 25,
                    child: const Icon(
                      Icons.star,
                      color: Colors.yellowAccent,
                      size: 40,
                    ), // Pembeda dengan data survey
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSideToolbar() {
    return Positioned(
      right: 20,
      bottom: 200,
      child: Column(
        children: [
          if (isMeasureMode && measurePoints.isNotEmpty) ...[
            _sideButton(
              Icons.undo,
              color: Colors.redAccent,
              onTap: () => setState(() => measurePoints.removeLast()),
            ),
            _sideButton(
              Icons.delete_sweep,
              color: Colors.red,
              onTap: () => setState(() => measurePoints.clear()),
            ),
          ],
          _sideButton(
            Icons.add,
            onTap: () => _mapController.move(
              currentCenter,
              _mapController.camera.zoom + 1,
            ),
          ),
          _sideButton(
            Icons.remove,
            onTap: () => _mapController.move(
              currentCenter,
              _mapController.camera.zoom - 1,
            ),
          ),
          _sideButton(
            Icons.straighten,
            color: isMeasureMode ? Colors.orange : Colors.black,
            onTap: () => setState(() {
              isMeasureMode = !isMeasureMode;
              if (!isMeasureMode) measurePoints.clear();
            }),
          ),
          _sideButton(
            isSatelliteMode ? Icons.map : Icons.layers,
            onTap: () => setState(() => isSatelliteMode = !isSatelliteMode),
          ),
          _sideButton(
            Icons.my_location,
            color: Colors.blue,
            onTap: _getCurrentLocation,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchbar() {
    return Positioned(
      top: 40,
      left: 15,
      right: 15,
      child: Row(
        children: [
          // Tombol Menu
          Builder(
            builder: (context) => GestureDetector(
              onTap: () => Scaffold.of(context).openDrawer(),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E272E).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.menu, color: Colors.white, size: 24),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Search Bar Selaras
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: const Color(0xFF1E272E).withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white10),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 5),
                ],
              ),
              child: TextField(
                controller: _searchController,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                onChanged: (value) {
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: "Cari lokasi survey...",
                  hintStyle: const TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  suffixIcon:
                      _searchController.text.isNotEmpty || searchMarker != null
                      ? IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear(); // Hapus teks di input
                              searchMarker = null; // Hapus tag kuning di peta
                            });
                          },
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.search,
                            color: Colors.blueAccent,
                            size: 20,
                          ),
                          onPressed: () =>
                              _searchLocation(_searchController.text),
                        ),
                ),
                onSubmitted: _searchLocation,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGNSSStatus() {
    return Positioned(
      top: 100,
      left: 15,
      right: 15,
      child: Container(
        height: 35,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
        decoration: BoxDecoration(
          color: const Color(0xFF1E272E).withOpacity(0.8),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _statusItem(Icons.check_circle, "FIXED", Colors.green),
            _statusItem(Icons.battery_full, "90%", Colors.white),
            _statusItem(Icons.satellite_alt, "15 Sat", Colors.blueAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPanel() => Positioned(
    bottom: 30,
    left: 20,
    right: 20,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E272E).withOpacity(0.9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _coordLabel("LAT", currentCenter.latitude.toStringAsFixed(6)),
              _coordLabel("LONG", currentCenter.longitude.toStringAsFixed(6)),
              _coordLabel("ALT", "115.2 m"),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Container(
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF019904), Color(0xFF01CC06)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ElevatedButton(
            onPressed: () => _showAttributeForm(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.gps_fixed, color: Colors.white),
                SizedBox(width: 15),
                Text(
                  "AMBIL DATA (SHOOT)",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildMeasureOverlay() {
    double d = _calculateDistance(measurePoints);
    double a = _calculateArea(measurePoints);
    return Positioned(
      top: 148,
      left: 15,
      right: 15,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Color(0xFF1E272E).withOpacity(0.8),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.orange.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _measureInfo("JARAK", "${d.toStringAsFixed(2)} m"),
            if (measurePoints.length >= 3)
              _measureInfo("LUAS", "${a.toStringAsFixed(2)} m²"),
          ],
        ),
      ),
    );
  }

  Widget _measureInfo(String l, String v) => Column(
    children: [
      Text(l, style: const TextStyle(color: Colors.orange, fontSize: 10)),
      Text(
        v,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
  Widget _statusItem(IconData i, String t, Color c) => Row(
    children: [
      Icon(i, color: c, size: 16),
      const SizedBox(width: 5),
      Text(t, style: const TextStyle(color: Colors.white, fontSize: 12)),
    ],
  );
  Widget _coordLabel(String l, String v) => Column(
    children: [
      Text(l, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      Text(
        v,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
  Widget _sideButton(
    IconData i, {
    Color color = Colors.black,
    VoidCallback? onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FloatingActionButton.small(
      heroTag: null,
      onPressed: onTap,
      backgroundColor: Colors.white,
      child: Icon(i, color: color),
    ),
  );

  Widget _buildCrosshair() => const Center(
    child: Icon(Icons.add_circle_outline, color: Colors.red, size: 40),
  );

  Widget _buildDrawer(BuildContext context) => Drawer(
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        DrawerHeader(
          decoration: const BoxDecoration(color: Color(0xFF003200)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                "assets/images/logo_technogis.png",
                width: 180,
                height: 100,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.location_on,
                    size: 50,
                    color: Color(0xFF1A237E),
                  );
                },
              ),
              const Text(
                "Surveyor: Rzy",
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.list),
          title: const Text("Daftar Hasil Survey"),
          onTap: () async {
            Navigator.pop(context); // Tutup drawer

            // Tunggu hasil kiriman dari SurveyListScreen
            final selectedPoint = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => SurveyListScreen()),
            );

            // Jika user memilih salah satu titik, gerakkan peta
            if (selectedPoint != null && selectedPoint is PointModel) {
              LatLng targetPos = LatLng(
                selectedPoint.latitude,
                selectedPoint.longitude,
              );

              _mapController.move(targetPos, 18.0); // Loncat ke lokasi
              setState(() {
                currentCenter = targetPos; // Update koordinat di panel bawah
              });

              // Munculkan dialog edit otomatis setelah sampai di lokasi
              _showEditDialog(selectedPoint);
            }
          },
        ),
        // --- TOMBOL EXPORT DENGAN POP-UP ---
        ListTile(
          leading: const Icon(Icons.file_download, color: Colors.green),
          title: const Text("Export Data (CSV)"),
          onTap: () {
            Navigator.pop(context); // Tutup Drawer
            _showExportDialog(); // Munculkan Pop-up
          },
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text("Tentang Aplikasi"),
          onTap: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}
