import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Penting untuk SystemChrome
import 'package:gissurvey/ui/map/gis_survey_screen.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  @override
  // ignore: library_private_types_in_public_api
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  double _progressValue = 0.0;
  late AnimationController _fadeController;
  late Animation<double> _fadeInAnimation;

  @override
  void initState() {
    super.initState();

    // Membuat Status Bar Transparan & Full Screen (Sama seperti Java getWindow)
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    // Menyembunyikan bar navigasi bawah sementara jika ingin benar-benar bersih
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // 1. Animasi Fade In Logo (3 detik agar smooth)
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _fadeInAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();

    // 2. Simulasi Progress Bar (Disesuaikan agar mencapai 100% dalam ~3.8 detik)
    Timer.periodic(const Duration(milliseconds: 5), (timer) {
      if (mounted) {
        setState(() {
          if (_progressValue >= 1.0) {
            timer.cancel();
          } else {
            _progressValue += 0.01;
          }
        });
      }
    });

    // 3. Pindah Halaman setelah 4 detik
    Timer(const Duration(seconds: 4), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => GisSurveyScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Hapus backgroundColor: Colors.white,
      body: Container(
        // 1. Menambahkan Dekorasi Gradien 3 Warna
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF004600), Color(0xFF003200), Color(0xFF001e00)],
            stops: [0.0, 0.5, 1.0], // Mengatur distribusi warna
          ),
        ),
        child: Stack(
          children: [
            // Background Dekorasi Bulatan
            Positioned(
              top: -50,
              right: -50,
              child: CircleAvatar(
                radius: 100,
                backgroundColor: const Color(0xFF1A237E).withOpacity(0.05),
              ),
            ),

            Center(
              child: FadeTransition(
                opacity: _fadeInAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      "assets/images/logo_technogis.png",
                      width: 200,
                      height: 200,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.location_on,
                          size: 100,
                          color: Color(0xFFFFFFFF),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "High-Precision Agricultural Mapping",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    const Text(
                      "Powered by LandCam Technologies",
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(
                          0xFFFFFFFF,
                        ), // Dipergelap sedikit agar kontras dengan gradien
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Progress Bar
            Positioned(
              bottom: 60,
              left: 60,
              right: 60,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _progressValue,
                      backgroundColor: Colors.white.withOpacity(0.5),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF39FF14),
                      ),
                      minHeight: 4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${(_progressValue * 100).toInt()}%",
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
