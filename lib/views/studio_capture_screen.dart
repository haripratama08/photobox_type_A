import 'dart:convert';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:photobox_pro/services/socket_services.dart';
import 'package:photobox_pro/services/storage_services.dart';
import 'package:provider/provider.dart';
import '../viewmodels/capture_viewmodel.dart';
import 'welcome_screen.dart';
import 'settings_screen.dart';

class StudioCaptureScreen extends StatelessWidget {
  final Map<String, dynamic> frameConfig;
  final String userName, userWA, userEmail;

  StudioCaptureScreen({
    Key? key,
    required this.frameConfig,
    required this.userName,
    required this.userWA,
    required this.userEmail,
  }) : super(key: key);

  final GlobalKey _previewKey = GlobalKey();

  Future<void> _processFinalImage(
      BuildContext context, CaptureViewModel vm) async {
    vm.stopSession();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                  color: Color(0xff0000cd), strokeWidth: 4),
              const SizedBox(height: 30),
              Text(
                "Mencetak & Mengirim Foto...",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.9), fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 300));

    try {
      RenderRepaintBoundary boundary = _previewKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      var byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      String base64Merged = base64Encode(byteData!.buffer.asUint8List());

      context.read<SocketService>().emit('send-results', {
        'userName': userName,
        'userWA': userWA,
        'userEmail': userEmail,
        'mergedImageBase64': base64Merged,
        'photos': vm.capturedPhotos,
        'printCopies': vm.printCopies,
      });
    } catch (e) {
      debugPrint("Gagal merender gambar: $e");
    }

    Future.delayed(const Duration(seconds: 4), () {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final vm = CaptureViewModel(
            context.read<SocketService>(), context.read<StorageService>());
        vm.initSession(frameConfig, userName, userWA, userEmail);
        return vm;
      },
      child: Consumer<CaptureViewModel>(
        builder: (context, vm, child) {
          bool isAllCaptured =
              vm.capturedPhotos.length == frameConfig['slot_count'];

          return Scaffold(
            backgroundColor: const Color(0xFF0F0F0F),
            extendBodyBehindAppBar:
                true, // Biarkan kamera tembus ke bawah AppBar
            appBar: AppBar(
              backgroundColor: Colors.black.withOpacity(0.4), // Semi transparan
              elevation: 0,
              toolbarHeight: 80,
              title: Row(
                children: [
                  _buildGlassPill(
                    icon: Icons.photo_library_rounded,
                    text:
                        "${vm.capturedPhotos.length}/${frameConfig['slot_count']} Foto",
                    color: const Color(0xff0000cd),
                  ),
                  const SizedBox(width: 15),
                  _buildGlassPill(
                    icon: Icons.timer_outlined,
                    text: "${vm.sessionDuration}s Sisa",
                    color: Colors.redAccent,
                  ),
                ],
              ),
              actions: [
                Container(
                  margin: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.settings_outlined,
                        color: Colors.white, size: 28),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SettingsScreen())),
                  ),
                ),
              ],
            ),
            body: Stack(
              children: [
                // LAYER 1: LIVE VIEW KAMERA
                Positioned.fill(
                  child: isAllCaptured
                      ? _buildPrintOptionsPanel(context, vm)
                      : (vm.liveViewBytes != null
                          ? Transform(
                              alignment: Alignment.center,
                              transform: vm.isMirror
                                  ? Matrix4.rotationY(math.pi)
                                  : Matrix4.identity(),
                              child: Image.memory(
                                vm.liveViewBytes!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                            )
                          : const Center(
                              child: CircularProgressIndicator(
                                  color: Color(0xff0000cd)),
                            )),
                ),

                // LAYER 2: COUNTDOWN MENGAMBANG
                if (vm.countdown > 0)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withOpacity(0.3), // Soft overlay
                      child: Center(
                        child: Text(
                          "${vm.countdown}",
                          style: TextStyle(
                            fontSize: 280,
                            color: Colors.white.withOpacity(0.95),
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(
                                  color: Colors.black.withOpacity(0.5),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // LAYER 3: PREVIEW FOTO YANG BARU DIAMBIL
                if (vm.tempPreviewPhoto != null) _buildPreviewOverlay(vm),

                // LAYER 4: TOMBOL SHUTTER KAMERA
                if (!vm.isCapturing &&
                    vm.tempPreviewPhoto == null &&
                    !isAllCaptured)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 50.0),
                      child: GestureDetector(
                        onTap: vm.startCaptureSequence,
                        child: Container(
                          width: 100,
                          height: 100,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white.withOpacity(0.8), width: 4),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // LAYER 5: PANEL HASIL FOTO (SIDEBAR KANAN)
                Positioned(
                  right: 30,
                  top: 110, // Menghindari bentrok dengan AppBar
                  bottom: 40,
                  width: 320,
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A)
                                .withOpacity(0.9), // Glassmorphism solid
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                                width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.5),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: _buildCollagePreview(vm),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (!vm.isFinalizing && !isAllCaptured)
                        Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                  color:
                                      const Color(0xff0000cd).withOpacity(0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5)),
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff0000cd),
                              minimumSize: const Size(double.infinity, 60),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15)),
                              elevation: 0,
                            ),
                            onPressed: vm.capturedPhotos.isNotEmpty
                                ? () => _processFinalImage(context, vm)
                                : null,
                            child: const Text(
                              "SELESAI LEBIH AWAL",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Komponen Indikator Atas
  Widget _buildGlassPill(
      {required IconData icon, required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildCollagePreview(CaptureViewModel vm) {
    return RepaintBoundary(
      key: _previewKey,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slots = frameConfig['slots'] as List<dynamic>;
            return Stack(
              fit: StackFit.expand,
              children: [
                Container(color: Colors.white),
                ...List.generate(slots.length, (index) {
                  if (index >= vm.capturedPhotos.length)
                    return const SizedBox.shrink();
                  final slot = slots[index] as Map<String, dynamic>;
                  return Positioned(
                    top: constraints.maxHeight * (slot['t'] as double),
                    left: constraints.maxWidth * (slot['l'] as double),
                    width: constraints.maxWidth * (slot['w'] as double),
                    height: constraints.maxHeight * (slot['h'] as double),
                    child: Container(
                      clipBehavior: Clip.hardEdge,
                      decoration: const BoxDecoration(color: Color(0xFF121212)),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          InteractiveViewer(
                            panEnabled: true,
                            minScale: 0.5,
                            maxScale: 4.0,
                            child: Transform.flip(
                              flipX: vm.isMirror,
                              child: Image.network(vm.capturedPhotos[index],
                                  fit: BoxFit.cover),
                            ),
                          ),
                          if (!vm.isFinalizing)
                            Positioned(
                              top: 5,
                              right: 5,
                              child: GestureDetector(
                                onTap: () => vm.removePhoto(index),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withOpacity(0.9),
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: const Icon(Icons.close,
                                      color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
                IgnorePointer(
                  child: Image.network(
                    frameConfig['asset_path'],
                    fit: BoxFit.fill,
                    errorBuilder: (c, e, s) => const Center(
                        child: Icon(Icons.broken_image, color: Colors.white24)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPreviewOverlay(CaptureViewModel vm) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.5), // Latar belakang meredup sedikit
        child: Padding(
          // Menggeser titik tengah ke kiri sebesar 350px agar menghindari Sidebar Kanan
          padding: const EdgeInsets.only(right: 350.0),
          child: Center(
            child: Container(
              width: 480, // Ukuran lebar pop-up
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A), // Warna card gelap elegan
                borderRadius: BorderRadius.circular(25),
                border:
                    Border.all(color: Colors.white.withOpacity(0.15), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.6),
                    blurRadius: 40,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize:
                    MainAxisSize.min, // Tinggi otomatis menyesuaikan isi
                children: [
                  const Text(
                    "Hasil Jepretan",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 320, // Preview foto dibuat lebih kecil
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Transform.flip(
                      flipX: vm.isMirror,
                      child: Image.network(vm.tempPreviewPhoto!,
                          fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 35),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: Colors.white.withOpacity(0.6), width: 2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 25, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white, size: 22),
                        onPressed: vm.retakePhoto,
                        label: const Text("ULANGI",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff0000cd),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 25, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                          elevation: 10,
                          shadowColor: const Color(0xff0000cd).withOpacity(0.5),
                        ),
                        icon: const Icon(Icons.check_circle_outline,
                            color: Colors.white, size: 22),
                        onPressed: vm.acceptPhoto,
                        label: const Text("SIMPAN",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrintOptionsPanel(BuildContext context, CaptureViewModel vm) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [Color(0xFF1E1E1E), Color(0xFF0F0F0F)],
          center: Alignment.center,
          radius: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded,
                color: Colors.greenAccent, size: 90),
          ),
          const SizedBox(height: 25),
          const Text("Sesi Foto Selesai!",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2)),
          const SizedBox(height: 10),
          Text("Pilih jumlah cetak fisik yang diinginkan.",
              style: TextStyle(
                  color: Colors.white.withOpacity(0.6), fontSize: 20)),
          const SizedBox(height: 50),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [1, 2, 3].map((n) {
              bool isSelected = vm.printCopies == n;
              return GestureDetector(
                onTap: () => vm.setPrintCopies(n),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 15),
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xff0000cd)
                        : const Color(0xFF1A1A1A),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withOpacity(0.1),
                        width: isSelected ? 3 : 1.5),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                                color: const Color(0xff0000cd).withOpacity(0.5),
                                blurRadius: 20,
                                offset: const Offset(0, 8))
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text("$n",
                        style: TextStyle(
                            fontSize: 36,
                            color: isSelected ? Colors.white : Colors.white54,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 60),
          Container(
            decoration: BoxDecoration(boxShadow: [
              BoxShadow(
                  color: Colors.green.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10))
            ]),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                padding:
                    const EdgeInsets.symmetric(horizontal: 50, vertical: 25),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
              onPressed: () => _processFinalImage(context, vm),
              icon: const Icon(Icons.print_rounded,
                  color: Colors.white, size: 30),
              label: Text("CETAK SEKARANG (${vm.printCopies} Lbr)",
                  style: const TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2)),
            ),
          )
        ],
      ),
    );
  }
}
