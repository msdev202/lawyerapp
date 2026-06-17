import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../providers/booking_provider.dart';
import '../../shared/widgets/primary_button.dart';

class BookingSummaryScreen extends ConsumerWidget {
  final BookingState booking;
  const BookingSummaryScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lawyer = booking.selectedLawyer!;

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
              backgroundImage: lawyer.photoUrl != null ? NetworkImage(lawyer.photoUrl!) : null,
              child: lawyer.photoUrl == null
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
            _DetailRow(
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
          label: 'Pay ${Helpers.formatFee(booking.totalFee)}',
          onPressed: () => _mockPay(context, ref),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Cancel',
          onPressed: () => context.pop(),
          bgColor: AppColors.dangerLight,
          textColor: AppColors.danger,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  void _mockPay(BuildContext context, WidgetRef ref) async {
    // Phase 1: mock payment success
    await Future.delayed(const Duration(milliseconds: 800));
    ref.read(bookingProvider.notifier).reset();
    if (context.mounted) {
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
