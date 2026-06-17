import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/lawyer_model.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/lawyer_provider.dart';
import '../../shared/widgets/primary_button.dart';
import 'consultation_type_step.dart';
import 'date_picker_step.dart';
import 'time_slot_step.dart';
import 'booking_summary_screen.dart';

class BookingScreen extends ConsumerWidget {
  final String lawyerId;
  const BookingScreen({super.key, required this.lawyerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lawyerState = ref.watch(lawyerProvider);
    final lawyer = lawyerState.all.where((l) => l.id == lawyerId).firstOrNull;

    if (lawyer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Consultation')),
        body: const Center(child: Text('Lawyer not found.')),
      );
    }

    final booking = ref.watch(bookingProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (booking.selectedLawyer?.id != lawyerId) {
        ref.read(bookingProvider.notifier).startBooking(lawyer);
      }
    });

    final steps = ['Type', 'Date', 'Slot', 'Summary'];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Book Consultation'),
        leading: IconButton(
          onPressed: () {
            if (booking.currentStep > 0) {
              ref.read(bookingProvider.notifier).prevStep();
            } else {
              context.pop();
            }
          },
          icon: const Icon(Icons.arrow_back_ios_rounded),
        ),
      ),
      body: Column(children: [
        // Step indicator
        Container(
          color: AppColors.cardBg,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: List.generate(steps.length, (i) {
            final done   = i < booking.currentStep;
            final active = i == booking.currentStep;
            return Expanded(child: Row(children: [
              Expanded(child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: done ? AppColors.success : active ? AppColors.navyButton : AppColors.slate200,
                      shape: BoxShape.circle,
                    ),
                    child: Center(child: done
                        ? const Icon(Icons.check_rounded, size: 14, color: AppColors.white)
                        : Text('${i + 1}', style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'Poppins',
                        color: active ? AppColors.white : AppColors.slate500))),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(steps[i], style: AppTextStyles.caption.copyWith(
                    color: done || active ? AppColors.navyButton : AppColors.slate500,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
              ])),
              if (i < steps.length - 1)
                Expanded(child: Container(
                    height: 2, margin: const EdgeInsets.only(bottom: 18),
                    color: done ? AppColors.success : AppColors.slate200)),
            ]));
          })),
        ),

        Expanded(child: _stepWidget(booking.currentStep, lawyer, booking, ref)),
      ]),
    );
  }

  Widget _stepWidget(int step, LawyerModel lawyer, BookingState booking, WidgetRef ref) {
    switch (step) {
      case 0: return ConsultationTypeStep(
        selected: booking.consultationType,
        onSelect: (t) => ref.read(bookingProvider.notifier).selectType(t),
      );
      case 1: return DatePickerStep(
        lawyer: lawyer,
        selected: booking.selectedDate,
        onSelect: (d) => ref.read(bookingProvider.notifier).selectDate(d),
      );
      case 2: return TimeSlotStep(
        lawyer: lawyer,
        selectedDate: booking.selectedDate,
        selectedSlot: booking.selectedSlot,
        onSelect: (s) => ref.read(bookingProvider.notifier).selectSlot(s),
      );
      case 3: return BookingSummaryScreen(booking: booking);
      default: return const SizedBox();
    }
  }
}
