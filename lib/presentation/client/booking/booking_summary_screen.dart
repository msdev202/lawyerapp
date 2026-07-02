import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/appointment_provider.dart';
import '../../../providers/lawyer_provider.dart';
import '../../../core/Services/api_client.dart';
import '../../shared/widgets/primary_button.dart';

class BookingSummaryScreen extends ConsumerStatefulWidget {
  final BookingState booking;
  const BookingSummaryScreen({super.key, required this.booking});

  @override
  ConsumerState<BookingSummaryScreen> createState() => _BookingSummaryScreenState();
}

class _BookingSummaryScreenState extends ConsumerState<BookingSummaryScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;

    // ✅ FIX: Guard against null selectedLawyer — can happen on first build
    // frame before startBooking() completes via addPostFrameCallback.
    final lawyer = booking.selectedLawyer;
    if (lawyer == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Booking Summary', style: AppTextStyles.heading3),
        const SizedBox(height: 4),
        Text('Review your booking details before payment.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
        const SizedBox(height: 24),

        // Lawyer card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.navyChip,
              backgroundImage: (lawyer.photoUrl != null && lawyer.photoUrl!.isNotEmpty)
                  ? NetworkImage(lawyer.photoUrl!)
                  : null,
              child: lawyer.photoUrl == null || lawyer.photoUrl!.isEmpty
                  ? Text(Helpers.initials(lawyer.name),
                  style: const TextStyle(color: AppColors.navyLight, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lawyer.name, style: AppTextStyles.heading4),
              const SizedBox(height: 2),
              Text(lawyer.caseTypes.take(2).join(', '),
                  style: AppTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            const Icon(Icons.verified_rounded, color: AppColors.gold),
          ]),
        ),
        const SizedBox(height: 16),

        // Booking details
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(children: [
            _DetailRow(
              icon: Icons.category_rounded,
              label: 'Consultation Type',
              value: booking.consultationType?.label ?? '-',
            ),
            const Divider(height: 20),
            _DetailRow(
              icon: Icons.calendar_today_rounded,
              label: 'Date',
              value: booking.selectedDate != null ? Helpers.formatDate(booking.selectedDate!) : '-',
            ),
            const Divider(height: 20),
            _DetailRow(
              icon: Icons.access_time_rounded,
              label: 'Time Slot',
              value: booking.selectedSlot != null
                  ? '${booking.selectedSlot!.startTime} – ${booking.selectedSlot!.endTime}'
                  : '-',
            ),
            const Divider(height: 20),
            const _DetailRow(
              icon: Icons.timer_rounded,
              label: 'Duration',
              value: '30 minutes',
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // Price breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.navyChip,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Consultation Fee', style: AppTextStyles.bodyMedium),
              Text(Helpers.formatFee(lawyer.consultationFee), style: AppTextStyles.bodyMedium),
            ]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Platform Fee', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
              Text('₹0', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.success)),
            ]),
            const Divider(height: 20, color: AppColors.navyLight),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Total Amount', style: AppTextStyles.heading4.copyWith(color: AppColors.navyPrimary)),
              Text(Helpers.formatFee(booking.totalFee),
                  style: AppTextStyles.heading3.copyWith(color: AppColors.navyButton)),
            ]),
          ]),
        ),
        const SizedBox(height: 24),

        // Razorpay note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.goldSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold.withOpacity(0.4)),
          ),
          child: Row(children: [
            const Icon(Icons.lock_rounded, color: AppColors.gold, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(
              'Secure payment via Razorpay. UPI, Card, Net Banking & Wallets accepted.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.gold),
            )),
          ]),
        ),
        const SizedBox(height: 24),

        GoldButton(
          label: _isProcessing ? 'Booking...' : 'Pay ${Helpers.formatFee(booking.totalFee)}',
          onPressed: _isProcessing ? null : () => _payAndBook(context),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Cancel',
          onPressed: _isProcessing ? null : () => context.pop(),
          bgColor: AppColors.dangerLight,
          textColor: AppColors.danger,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _payAndBook(BuildContext context) async {
    final booking = widget.booking;
    final lawyer = booking.selectedLawyer;

    if (lawyer == null ||
        booking.consultationType == null ||
        booking.selectedDate == null ||
        booking.selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all booking steps first.')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    // ── Re-check the slot is still free right before paying ────────────
    // The slot list on the previous screen may be a minute or two stale
    // by the time the user reaches Pay (they may have taken time on the
    // consultation-type/date/summary steps, or someone else booked it
    // in the meantime). Re-fetching here catches that instead of letting
    // them "pay" for a slot that's already gone.
    try {
      final freshSlots = await ref.read(lawyerRepositoryProvider).getAvailableSlots(
        firebaseUid: lawyer.id,
        date: '${booking.selectedDate!.year}-'
            '${booking.selectedDate!.month.toString().padLeft(2, '0')}-'
            '${booking.selectedDate!.day.toString().padLeft(2, '0')}',
      );
      if (!freshSlots.contains(booking.selectedSlot!.startTime)) {
        if (!mounted) return;
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(
              'That slot was just booked by someone else. Please pick another time.')),
        );
        ref.read(bookingProvider.notifier).clearSlotAndReturnToSelection();
        return;
      }
    } catch (_) {
      // If the availability re-check itself fails (network blip etc.),
      // don't block the user — fall through and let /booking/create be
      // the final source of truth, same as before this fix.
    }

    String? paymentId;
    await Future.delayed(const Duration(milliseconds: 600));
    paymentId = 'mock_pay_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final appointment = await ref.read(appointmentProvider.notifier).bookAppointment(
        lawyerId: lawyer.id,
        lawyerName: lawyer.name,
        date: booking.selectedDate!,
        timeSlot: booking.selectedSlot!.startTime,
        consultationType: booking.consultationType!,
        fee: booking.totalFee,
        paymentId: paymentId,
      );

      if (!mounted) return;

      if (appointment == null) {
        final err = ref.read(appointmentProvider).error ?? 'Booking failed. Please try again.';
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
        return;
      }

      ref.read(bookingProvider.notifier).reset();

      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(color: AppColors.successLight, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Booking Confirmed!', style: AppTextStyles.heading3.copyWith(color: AppColors.success)),
            const SizedBox(height: 8),
            Text('Your consultation has been booked. Chat with your lawyer is now unlocked.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Go to My Appointments',
              onPressed: () {
                Navigator.pop(context);
                context.go('/client/appointments');
              },
            ),
          ]),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      final alreadyBooked = e.message.toLowerCase().contains('already booked');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(alreadyBooked
            ? 'That slot was just booked by someone else. Please pick another time.'
            : 'Booking failed: ${e.message}')),
      );
      if (alreadyBooked) {
        ref.read(bookingProvider.notifier).clearSlotAndReturnToSelection();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Something went wrong: $e')),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: AppColors.navyLight, size: 18),
    const SizedBox(width: 12),
    Expanded(child: Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500))),
    Text(value, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
  ]);
}
