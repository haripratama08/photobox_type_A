import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'registration_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Matikan Mesin?"),
        content: const Text("Tindakan ini akan menutup aplikasi Photobooth."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text("BATAL", style: TextStyle(color: Color(0xff0000cd))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => windowManager.close(),
            child: const Text("MATIKAN", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/IMG_5576.PNG"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // ignore: deprecated_member_use
          Container(color: Colors.black.withOpacity(0.3)),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                    height: 430), // Sesuaikan dengan layout gambar Anda
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 60, vertical: 25),
                    backgroundColor: const Color(0xff0000cd),
                    elevation: 10,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const RegistrationScreen()),
                  ),
                  child: const Text(
                    "START",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 80,
        // ignore: deprecated_member_use
        color: const Color(0xFF1A1A1A).withOpacity(0.9),
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.circle, color: Colors.green, size: 16),
                SizedBox(width: 10),
                Text("Sistem Aktif",
                    style: TextStyle(color: Colors.white70, fontSize: 16)),
              ],
            ),
            IconButton(
              iconSize: 30,
              icon:
                  const Icon(Icons.power_settings_new, color: Colors.redAccent),
              onPressed: () => _showExitDialog(context),
            ),
          ],
        ),
      ),
    );
  }
}
