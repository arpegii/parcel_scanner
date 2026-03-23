import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:parcel_scanner/models/rider.dart';

class SuccessScreen extends StatelessWidget {
  final Rider rider;
  final int assignedCount;
  final int skippedCount;
  const SuccessScreen({super.key, required this.rider, required this.assignedCount, required this.skippedCount});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: [
            const Spacer(),
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFF00D4AA).withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00D4AA).withOpacity(0.4), width: 2),
              ),
              child: const Icon(Icons.done_all_rounded, color: Color(0xFF00D4AA), size: 48),
            ).animate().scale(begin: const Offset(0, 0), end: const Offset(1, 1), duration: 500.ms, curve: Curves.elasticOut).fadeIn(),
            const SizedBox(height: 32),
            Text('Parcels Assigned!', style: GoogleFonts.spaceGrotesk(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white), textAlign: TextAlign.center).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 12),
            Text('Successfully assigned to\n${rider.fullName}', style: GoogleFonts.spaceGrotesk(fontSize: 16, color: const Color(0xFF8E8E93), height: 1.5), textAlign: TextAlign.center).animate().fadeIn(delay: 400.ms),
            const SizedBox(height: 40),
            Row(children: [
              Expanded(child: _ResultCard(value: '$assignedCount', label: 'Parcels\nAssigned', color: const Color(0xFF00D4AA), icon: Icons.check_circle_outline)),
              if (skippedCount > 0) ...[
                const SizedBox(width: 12),
                Expanded(child: _ResultCard(value: '$skippedCount', label: 'Parcels\nSkipped', color: const Color(0xFFFF9F0A), icon: Icons.warning_amber_rounded)),
              ],
            ]).animate().fadeIn(delay: 500.ms),
            const Spacer(),
            SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/riders'),
                icon: const Icon(Icons.person_search_rounded),
                label: const Text('Assign Another Rider'),
              ),
            ).animate().fadeIn(delay: 600.ms),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.go('/riders'),
                icon: const Icon(Icons.home_rounded, color: Color(0xFF8E8E93)),
                label: const Text('Back to Home', style: TextStyle(color: Color(0xFF8E8E93))),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF2C2C2E)), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ).animate().fadeIn(delay: 650.ms),
          ]),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final String value; final String label; final Color color; final IconData icon;
  const _ResultCard({required this.value, required this.label, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.3))),
    child: Column(children: [
      Icon(icon, color: color, size: 28),
      const SizedBox(height: 8),
      Text(value, style: GoogleFonts.spaceGrotesk(fontSize: 40, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w600, height: 1.4), textAlign: TextAlign.center),
    ]),
  );
}
