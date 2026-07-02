import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';
import '../../../providers/lawyer_provider.dart';
import '../../../providers/booking_provider.dart';

/// Fetches available slots from GET /lawyer/available-slots/{uid}?date=YYYY-MM-DD
/// Generates all 30-min slots between the lawyer's startTime–endTime,
/// then marks as booked anything NOT in the API's availableSlots list.
class TimeSlotStep extends ConsumerStatefulWidget {
  final LawyerModel lawyer;
  final DateTime? selectedDate;
  final TimeSlot? selectedSlot;
  final void Function(TimeSlot) onSelect;

  const TimeSlotStep({
    super.key,
    required this.lawyer,
    required this.selectedDate,
    required this.selectedSlot,
    required this.onSelect,
  });

  @override
  ConsumerState<TimeSlotStep> createState() => _TimeSlotStepState();
}

class _TimeSlotStepState extends ConsumerState<TimeSlotStep> {
  // ✅ FIX: start as true so the first build shows the spinner, not blank
  bool _loading = true;
  String? _error;
  List<String>? _availableSlots;

  @override
  void initState() {
    super.initState();
    _fetchAvailability();
  }

  @override
  void didUpdateWidget(covariant TimeSlotStep old) {
    super.didUpdateWidget(old);
    if (old.selectedDate != widget.selectedDate ||
        old.lawyer.id != widget.lawyer.id) {
      _fetchAvailability();
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _fetchAvailability() async {
    final date = widget.selectedDate;
    if (date == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _availableSlots = null;
    });
    try {
      final repo = ref.read(lawyerRepositoryProvider);
      final slots = await repo.getAvailableSlots(
        firebaseUid: widget.lawyer.id,
        date: _fmtDate(date),
      );
      if (!mounted) return;
      setState(() {
        _availableSlots = slots;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<String> _generateSlots(String startTime, String endTime) {
    final start = _parseTime(startTime);
    final end = _parseTime(endTime);
    if (start == null || end == null) return [];
    final slots = <String>[];
    var current = start;
    while (current.isBefore(end)) {
      slots.add(_formatTime(current));
      current = current.add(const Duration(minutes: 30));
    }
    return slots;
  }

  DateTime? _parseTime(String t) {
    t = t.trim();
    final is12 = t.toUpperCase().contains('AM') || t.toUpperCase().contains('PM');
    if (is12) {
      final isPm = t.toUpperCase().contains('PM');
      final clean = t.replaceAll(RegExp(r'[AaPpMm\s]'), '');
      final parts = clean.split(':');
      if (parts.length < 2) return null;
      int h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      if (isPm && h != 12) h += 12;
      if (!isPm && h == 12) h = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, h, m);
    } else {
      final parts = t.split(':');
      if (parts.length < 2) return null;
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, h, m);
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour;
    final m = dt.minute;
    final isPm = h >= 12;
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final hh = h12.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return '$hh:$mm ${isPm ? 'PM' : 'AM'}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// A slot is "past" only when the selected date is today AND the slot's
  /// start time has already gone by. Future dates are never past.
  bool _isPastSlot(String slotTime) {
    final date = widget.selectedDate;
    if (date == null) return false;
    final now = DateTime.now();
    if (!_isSameDay(date, now)) return false;

    final parsed = _parseTime(slotTime); // uses today's date internally
    if (parsed == null) return false;
    final slotDateTime =
    DateTime(date.year, date.month, date.day, parsed.hour, parsed.minute);
    return slotDateTime.isBefore(now);
  }

  String _normalize(String t) {
    final dt = _parseTime(t);
    return dt == null ? t.trim() : _formatTime(dt);
  }

  String _endTimeFor(String startTime) {
    final start = _parseTime(startTime);
    if (start == null) return startTime;
    return _formatTime(start.add(const Duration(minutes: 30)));
  }

  String _rangeLabel(String startTime) {
    final start = _parseTime(startTime);
    if (start == null) return startTime;
    final end = start.add(const Duration(minutes: 30));
    final startIsPm = start.hour >= 12;
    final endIsPm = end.hour >= 12;
    final startH12 = start.hour == 0 ? 12 : (start.hour > 12 ? start.hour - 12 : start.hour);
    final endH12 = end.hour == 0 ? 12 : (end.hour > 12 ? end.hour - 12 : end.hour);
    final startStr = '$startH12:${start.minute.toString().padLeft(2, '0')}';
    final endStr = '$endH12:${end.minute.toString().padLeft(2, '0')} ${endIsPm ? 'PM' : 'AM'}';
    if (startIsPm == endIsPm) return '$startStr - $endStr';
    return '$startStr ${startIsPm ? 'PM' : 'AM'} - $endStr';
  }

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: all branches return Column+Expanded so the parent Expanded
    // always gets a bounded widget — no more "infinite width" crashes.

    if (_loading) {
      return Column(children: [
        const Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Loading available slots...'),
              ],
            ),
          ),
        ),
      ]);
    }

    if (_error != null) {
      return Column(children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.danger),
                const SizedBox(height: 12),
                Text('Could not load availability', style: AppTextStyles.heading4),
                const SizedBox(height: 4),
                Text(_error!, textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _fetchAvailability,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.navyButton),
                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
                ),
              ]),
            ),
          ),
        ),
      ]);
    }

    // Build full slot list from lawyer's availability config
    final rawSlots = widget.lawyer.timeSlots;
    List<String> allSlotTimes = [];

    if (rawSlots.isNotEmpty) {
      for (final ts in rawSlots) {
        allSlotTimes.addAll(_generateSlots(ts.startTime, ts.endTime));
      }
      allSlotTimes = allSlotTimes.toSet().toList();
    }

    // Fallback: if no lawyer slots configured, use whatever the API returned
    if (allSlotTimes.isEmpty && _availableSlots != null) {
      allSlotTimes = List<String>.from(_availableSlots!);
    }

    final freeSet = (_availableSlots ?? []).map(_normalize).toSet();

    if (allSlotTimes.isEmpty) {
      return Column(children: [
        Expanded(
          child: Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.event_busy_rounded, size: 48, color: AppColors.slate200),
              const SizedBox(height: 12),
              Text('No slots available for this date',
                  style: AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
              const SizedBox(height: 8),
              Text('Please try a different date',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate400)),
            ]),
          ),
        ),
      ]);
    }

    final freeCount = allSlotTimes
        .where((s) => freeSet.contains(s) && !_isPastSlot(s))
        .length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            children: [
              Text('Select Time Slot', style: AppTextStyles.heading3),
              const SizedBox(height: 4),
              if (widget.selectedDate != null)
                Text(
                  Helpers.formatDate(widget.selectedDate!),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.navyButton,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                '$freeCount slot${freeCount == 1 ? '' : 's'} available',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500),
              ),
              const SizedBox(height: 20),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.4,
                ),
                itemCount: allSlotTimes.length,
                itemBuilder: (_, i) {
                  final slotTime = allSlotTimes[i];
                  final isBooked = !freeSet.contains(slotTime);
                  final isPast = _isPastSlot(slotTime);
                  final booked = isBooked || isPast; // greyed out either way
                  final sel = widget.selectedSlot?.startTime == slotTime;
                  return GestureDetector(
                    onTap: booked ? null : () => widget.onSelect(
                      TimeSlot(startTime: slotTime, endTime: _endTimeFor(slotTime)),
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: booked
                            ? AppColors.slate50
                            : sel
                            ? AppColors.navyButton
                            : AppColors.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: booked
                              ? AppColors.slate200
                              : sel
                              ? AppColors.navyButton
                              : AppColors.divider,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _rangeLabel(slotTime),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: booked
                                  ? AppColors.slate300
                                  : sel
                                  ? AppColors.white
                                  : AppColors.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isPast ? 'Past' : (isBooked ? 'Booked' : 'Available'),
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'Poppins',
                              color: booked
                                  ? AppColors.slate300
                                  : sel
                                  ? AppColors.navyChip
                                  : AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),
              Row(children: [
                _legend(AppColors.navyButton, 'Selected'),
                const SizedBox(width: 16),
                _legend(AppColors.cardBg, 'Available'),
                const SizedBox(width: 16),
                _legend(AppColors.slate50, 'Booked'),
              ]),
            ],
          ),
        ),

        // ── Sticky confirm bar ───────────────────────────────────────────
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.selectedSlot != null
                        ? '${_rangeLabel(widget.selectedSlot!.startTime)} selected'
                        : 'Select a slot to continue',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: widget.selectedSlot != null
                          ? AppColors.navyPrimary
                          : AppColors.slate400,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 180,
                  child: ElevatedButton(
                    onPressed: widget.selectedSlot == null
                        ? null
                        : () => ref.read(bookingProvider.notifier).nextStep(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navyButton,
                      disabledBackgroundColor: AppColors.slate200,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Confirm Date & Time',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(children: [
    Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.divider),
      ),
    ),
    const SizedBox(width: 6),
    Text(label, style: AppTextStyles.caption),
  ]);
}