import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/lawyer_model.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/lawyer_provider.dart';
import 'consultation_type_step.dart';
import 'date_picker_step.dart';
import 'time_slot_step.dart';
import 'booking_summary_screen.dart';

class BookingScreen extends ConsumerWidget {
  final String lawyerId;
  const BookingScreen({super.key, required this.lawyerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(lawyerDetailProvider(lawyerId));

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Book Consultation'),
          backgroundColor: AppColors.navyPrimary,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Book Consultation')),
        body: Center(child: Text('Failed to load lawyer: $e')),
      ),
      data: (lawyer) => _BookingBody(lawyerId: lawyerId, lawyer: lawyer),
    );
  }
}

class _BookingBody extends ConsumerStatefulWidget {
  final String lawyerId;
  final LawyerModel lawyer;
  const _BookingBody({required this.lawyerId, required this.lawyer});

  @override
  ConsumerState<_BookingBody> createState() => _BookingBodyState();
}

class _BookingBodyState extends ConsumerState<_BookingBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(bookingProvider.notifier).startBooking(widget.lawyer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final booking = ref.watch(bookingProvider);
    final lawyer = widget.lawyer;
    final steps = ['Type', 'Date', 'Slot', 'Summary'];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navyPrimary,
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
      body: Column(
        children: [
          // Step indicator
          Container(
            color: AppColors.cardBg,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              children: List.generate(steps.length, (i) {
                final done = i < booking.currentStep;
                final active = i == booking.currentStep;
                return Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: done
                                        ? AppColors.success
                                        : active
                                        ? AppColors.navyButton
                                        : AppColors.slate200,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: done
                                        ? const Icon(Icons.check_rounded,
                                        size: 14, color: AppColors.white)
                                        : Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'Poppins',
                                        color: active
                                            ? AppColors.white
                                            : AppColors.slate500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              steps[i],
                              style: AppTextStyles.caption.copyWith(
                                color: done || active
                                    ? AppColors.navyButton
                                    : AppColors.slate500,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            height: 2,
                            margin: const EdgeInsets.only(bottom: 18),
                            color: done
                                ? AppColors.success
                                : AppColors.slate200,
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ),
          ),

          // Step content — IndexedStack keeps all children laid out
          // with proper bounded constraints, avoiding the unconstrained-
          // width crash that KeyedSubtree caused on step transitions.
          Expanded(
            child: IndexedStack(
              index: booking.currentStep,
              children: [
                ConsultationTypeStep(
                  selected: booking.consultationType,
                  onSelect: (t) =>
                      ref.read(bookingProvider.notifier).selectType(t),
                ),
                DatePickerStep(
                  lawyer: lawyer,
                  selected: booking.selectedDate,
                  onSelect: (d) =>
                      ref.read(bookingProvider.notifier).selectDate(d),
                ),
                TimeSlotStep(
                  key: ValueKey('slots_${booking.slotRefreshTick}'),
                  lawyer: lawyer,
                  selectedDate: booking.selectedDate,
                  selectedSlot: booking.selectedSlot,
                  onSelect: (s) =>
                      ref.read(bookingProvider.notifier).selectSlot(s),
                ),
                BookingSummaryScreen(booking: booking),
              ],
            ),
          ),
        ],
      ),
    );
  }
}