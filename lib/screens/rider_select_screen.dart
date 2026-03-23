import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:parcel_scanner/models/rider.dart';
import 'package:parcel_scanner/services/supabase_service.dart';

class RiderSelectScreen extends StatefulWidget {
  const RiderSelectScreen({super.key});
  @override
  State<RiderSelectScreen> createState() => _RiderSelectScreenState();
}

class _RiderSelectScreenState extends State<RiderSelectScreen> {
  List<Rider> _riders = [];
  List<Rider> _filtered = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRiders();
  }

  Future<void> _loadRiders() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final riders = await SupabaseService.getActiveRiders();
      setState(() {
        _riders = riders;
        _filtered = riders;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load riders. Pull down to refresh.';
        _isLoading = false;
      });
    }
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _filtered = _riders
          .where((r) =>
              r.fullName.toLowerCase().contains(query.toLowerCase()) ||
              (r.username?.toLowerCase().contains(query.toLowerCase()) ??
                  false))
          .toList();
    });
  }

  Future<void> _signOut() async {
    await SupabaseService.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Rider'),
        actions: [
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Who are you\nassigning to?',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 4),
                Text(
                  '${_riders.length} online rider${_riders.length != 1 ? 's' : ''}',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    color: const Color(0xFF8E8E93),
                  ),
                ).animate().fadeIn(delay: 100.ms),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: _onSearch,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Search rider name or username...',
                prefixIcon:
                    Icon(Icons.search_rounded, color: Color(0xFF8E8E93)),
              ),
            ).animate().fadeIn(delay: 150.ms),
          ),

          const SizedBox(height: 16),

          // Rider list
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFE53935),
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline,
                                color: Color(0xFFE53935), size: 48),
                            const SizedBox(height: 16),
                            Text(_error!,
                                style:
                                    const TextStyle(color: Color(0xFF8E8E93))),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadRiders,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filtered.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.person_search_rounded,
                                    color: Color(0xFF8E8E93), size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No riders match "$_searchQuery"'
                                      : 'No online riders found',
                                  style:
                                      const TextStyle(color: Color(0xFF8E8E93)),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadRiders,
                            color: const Color(0xFFE53935),
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 4),
                              itemCount: _filtered.length,
                              itemBuilder: (context, index) {
                                final rider = _filtered[index];
                                return _RiderCard(
                                  rider: rider,
                                  onTap: () =>
                                      context.push('/scanner', extra: rider),
                                  index: index,
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _RiderCard extends StatelessWidget {
  final Rider rider;
  final VoidCallback onTap;
  final int index;

  const _RiderCard({
    required this.rider,
    required this.onTap,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2C2C2E)),
            ),
            child: Row(
              children: [
                // ── Profile picture ──────────────────────────
                _ProfileAvatar(rider: rider),

                const SizedBox(width: 14),

                // ── Rider info ───────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rider.fullName,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (rider.username != null)
                        Text(
                          '@${rider.username}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8E8E93),
                          ),
                        ),
                      if (rider.pnumber != null)
                        Text(
                          rider.pnumber!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8E8E93),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Online indicator + chevron ────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF34C759),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Online',
                          style: TextStyle(
                            color: Color(0xFF34C759),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF8E8E93),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      )
          .animate()
          .fadeIn(delay: Duration(milliseconds: 50 * index), duration: 300.ms)
          .slideX(begin: 0.1),
    );
  }
}

// ── Profile Avatar ─────────────────────────────────────────────

class _ProfileAvatar extends StatelessWidget {
  final Rider rider;
  const _ProfileAvatar({required this.rider});

  @override
  Widget build(BuildContext context) {
    final hasPhoto = rider.profileUrl != null &&
        rider.profileUrl!.isNotEmpty &&
        rider.profileUrl!.startsWith('http');

    if (hasPhoto) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          rider.profileUrl!,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _InitialsAvatar(rider: rider);
          },
          errorBuilder: (context, error, stackTrace) {
            return _InitialsAvatar(rider: rider);
          },
        ),
      );
    }

    return _InitialsAvatar(rider: rider);
  }
}

class _InitialsAvatar extends StatelessWidget {
  final Rider rider;
  const _InitialsAvatar({required this.rider});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFE53935).withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE53935).withOpacity(0.3),
        ),
      ),
      child: Center(
        child: Text(
          rider.initials,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFFE53935),
          ),
        ),
      ),
    );
  }
}
