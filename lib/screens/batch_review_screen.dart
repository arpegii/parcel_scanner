import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:parcel_scanner/models/rider.dart';
import 'package:parcel_scanner/models/parcel.dart';
import 'package:parcel_scanner/services/supabase_service.dart';

class BatchReviewScreen extends StatefulWidget {
  final Rider rider;
  final List<int> scannedIds;
  const BatchReviewScreen(
      {super.key, required this.rider, required this.scannedIds});
  @override
  State<BatchReviewScreen> createState() => _BatchReviewScreenState();
}

class _BatchReviewScreenState extends State<BatchReviewScreen> {
  late List<int> _ids;
  Map<int, Parcel> _parcelDetails = {};
  bool _isValidating = true;
  bool _isSubmitting = false;
  String _submittingMessage = 'Assigning...';
  int _uploadedCount = 0;
  int _totalToAssign = 0;

  @override
  void initState() {
    super.initState();
    _ids = List<int>.from(widget.scannedIds);
    _validateParcels();
  }

  Future<void> _validateParcels() async {
    try {
      final details = await SupabaseService.validateParcelIds(_ids);
      setState(() {
        _parcelDetails = details;
        _isValidating = false;
      });
    } catch (e) {
      setState(() => _isValidating = false);
    }
  }

  void _removeParcel(int id) {
    setState(() {
      _ids.remove(id);
      _parcelDetails.remove(id);
    });
  }

  Future<void> _confirmAssignment() async {
    // Count how many will actually be assigned
    final toAssign = _ids
        .where((id) =>
            _parcelDetails.containsKey(id) &&
            _parcelDetails[id]?.isAlreadyAssigned == false)
        .toList();

    setState(() {
      _isSubmitting = true;
      _uploadedCount = 0;
      _totalToAssign = toAssign.length;
      _submittingMessage = 'Generating QR images... (0/${toAssign.length})';
    });

    try {
      final result = await SupabaseService.assignParcelsToRider(
        parcelIds: _ids,
        riderId: widget.rider.userId,
        onProgress: (uploaded, total) {
          // Update progress message as each QR is uploaded
          if (mounted) {
            setState(() {
              _uploadedCount = uploaded;
              _submittingMessage = uploaded == total
                  ? 'Saving assignments...'
                  : 'Generating QR images... ($uploaded/$total)';
            });
          }
        },
      );

      if (mounted) {
        context.go('/success', extra: {
          'rider': widget.rider,
          'assignedCount': result.assigned,
          'skippedCount':
              result.alreadyAssigned.length + result.notFound.length,
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF453A)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final alreadyAssigned = _ids
        .where((id) => _parcelDetails[id]?.isAlreadyAssigned == true)
        .toList();
    final notInDb =
        _ids.where((id) => !_parcelDetails.containsKey(id)).toList();
    final toAssign = _ids
        .where((id) =>
            _parcelDetails.containsKey(id) &&
            _parcelDetails[id]?.isAlreadyAssigned == false)
        .toList();

    return Scaffold(
      appBar: AppBar(
          title: const Text('Review Batch'),
          leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: _isSubmitting ? null : () => context.pop())),
      body: Column(children: [
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2C2C2E))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.person_rounded,
                  color: Color(0xFF00D4AA), size: 18),
              const SizedBox(width: 8),
              Text('Assigning to: ${widget.rider.fullName}',
                  style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _StatChip(
                  label: 'To Assign',
                  count: toAssign.length,
                  color: const Color(0xFF00D4AA)),
              const SizedBox(width: 8),
              _StatChip(
                  label: 'Already Assigned',
                  count: alreadyAssigned.length,
                  color: const Color(0xFFFF9F0A)),
              const SizedBox(width: 8),
              _StatChip(
                  label: 'Not Found',
                  count: notInDb.length,
                  color: const Color(0xFFFF453A)),
            ]),
          ]),
        ).animate().fadeIn(),

        // ── Progress overlay while submitting ──
        if (_isSubmitting)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: const Color(0xFF00D4AA).withOpacity(0.4)),
            ),
            child: Column(children: [
              Row(children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF00D4AA)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _submittingMessage,
                    style: GoogleFonts.spaceGrotesk(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                ),
              ]),
              if (_totalToAssign > 0) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _totalToAssign == 0
                        ? 0
                        : _uploadedCount / _totalToAssign,
                    backgroundColor: const Color(0xFF2C2C2E),
                    color: const Color(0xFF00D4AA),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_uploadedCount of $_totalToAssign QR images generated',
                  style:
                      const TextStyle(color: Color(0xFF8E8E93), fontSize: 12),
                ),
              ],
            ]),
          ),

        Expanded(
          child: _isValidating
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(color: Color(0xFF00D4AA)),
                  SizedBox(height: 16),
                  Text('Validating parcels...',
                      style: TextStyle(color: Color(0xFF8E8E93))),
                ]))
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                      if (_isSubmitting) const SizedBox(height: 12),
                      if (toAssign.isNotEmpty) ...[
                        _SectionHeader(
                            label: 'Will Be Assigned (${toAssign.length})',
                            color: const Color(0xFF00D4AA)),
                        ...toAssign.asMap().entries.map((e) => _ParcelTile(
                            parcelId: e.value,
                            parcel: _parcelDetails[e.value],
                            statusColor: const Color(0xFF00D4AA),
                            statusIcon: Icons.check_circle_outline,
                            onRemove: () => _removeParcel(e.value),
                            index: e.key)),
                        const SizedBox(height: 16),
                      ],
                      if (alreadyAssigned.isNotEmpty) ...[
                        _SectionHeader(
                            label:
                                'Already Assigned - will be skipped (${alreadyAssigned.length})',
                            color: const Color(0xFFFF9F0A)),
                        ...alreadyAssigned.asMap().entries.map((e) =>
                            _ParcelTile(
                                parcelId: e.value,
                                parcel: _parcelDetails[e.value],
                                statusColor: const Color(0xFFFF9F0A),
                                statusIcon: Icons.warning_amber_rounded,
                                onRemove: () => _removeParcel(e.value),
                                index: e.key)),
                        const SizedBox(height: 16),
                      ],
                      if (notInDb.isNotEmpty) ...[
                        _SectionHeader(
                            label:
                                'Not Found - will be skipped (${notInDb.length})',
                            color: const Color(0xFFFF453A)),
                        ...notInDb.asMap().entries.map((e) => _ParcelTile(
                            parcelId: e.value,
                            parcel: null,
                            statusColor: const Color(0xFFFF453A),
                            statusIcon: Icons.error_outline,
                            onRemove: () => _removeParcel(e.value),
                            index: e.key)),
                      ],
                      const SizedBox(height: 80),
                    ]),
        ),

        Container(
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
          decoration: const BoxDecoration(
              color: Color(0xFF0A0A0A),
              border: Border(top: BorderSide(color: Color(0xFF2C2C2E)))),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (toAssign.isEmpty || _isSubmitting)
                  ? null
                  : _confirmAssignment,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.done_all_rounded),
              label: Text(_isSubmitting
                  ? _submittingMessage
                  : toAssign.isEmpty
                      ? 'Nothing to assign'
                      : 'Confirm & Assign ${toAssign.length} Parcel${toAssign.length != 1 ? "s" : ""}'),
            ),
          ),
        ),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final Color color;
  const _SectionHeader({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: GoogleFonts.spaceGrotesk(
                color: color, fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

class _ParcelTile extends StatelessWidget {
  final int parcelId;
  final Parcel? parcel;
  final Color statusColor;
  final IconData statusIcon;
  final VoidCallback onRemove;
  final int index;
  const _ParcelTile(
      {required this.parcelId,
      required this.parcel,
      required this.statusColor,
      required this.statusIcon,
      required this.onRemove,
      required this.index});
  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key('review_$parcelId'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 16),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
              color: const Color(0xFFFF453A).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.delete_outline, color: Color(0xFFFF453A))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withOpacity(0.3))),
        child: Row(children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Parcel #$parcelId',
                    style: GoogleFonts.spaceGrotesk(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                if (parcel?.recipientName != null)
                  Text(parcel!.recipientName!,
                      style: const TextStyle(
                          color: Color(0xFF8E8E93), fontSize: 13)),
                if (parcel?.address != null)
                  Text(parcel!.address!,
                      style: const TextStyle(
                          color: Color(0xFF8E8E93), fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ])),
        ]),
      )
          .animate()
          .fadeIn(delay: Duration(milliseconds: 40 * index), duration: 250.ms),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _StatChip(
      {required this.label, required this.count, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withOpacity(0.3))),
          child: Column(children: [
            Text('$count',
                style: GoogleFonts.spaceGrotesk(
                    color: color, fontWeight: FontWeight.w800, fontSize: 22)),
            Text(label,
                style: TextStyle(
                    color: color.withOpacity(0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ]),
        ),
      );
}
