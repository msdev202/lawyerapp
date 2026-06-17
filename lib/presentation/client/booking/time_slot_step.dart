import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';

class TimeSlotStep extends StatelessWidget {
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
  Widget build(BuildContext context) {
    // Phase 1: show all lawyer slots; mark first 2 as booked for demo
    final slots = lawyer.timeSlots;
    final bookedIndices = {0, 2}; // mock booked slots

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Select Time Slot', style: AppTextStyles.heading3),
        const SizedBox(height: 4),
        if (selectedDate != null)
          Text(Helpers.formatDate(selectedDate!),
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyButton, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('${lawyer.maxBookingsPerDay} slots available today',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
        const SizedBox(height: 20),

        if (slots.isEmpty)
          Center(child: Column(children: [
            const Icon(Icons.event_busy_rounded, size: 48, color: AppColors.slate200),
            const SizedBox(height: 12),
            Text('No slots available', style: AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
          ]))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 12,
              mainAxisSpacing: 12, childAspectRatio: 2.4,
            ),
            itemCount: slots.length,
            itemBuilder: (_, i) {
              final slot   = slots[i];
              final booked = bookedIndices.contains(i);
              final sel    = selectedSlot?.startTime == slot.startTime;
              return GestureDetector(
                onTap: booked ? null : () => onSelect(slot),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: booked ? AppColors.slate50
                        : sel    ? AppColors.navyButton
                        : AppColors.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: booked ? AppColors.slate200
                          : sel    ? AppColors.navyButton
                          : AppColors.divider,
                      width: sel ? 2 : 1,
                    ),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(slot.startTime, style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'Poppins',
                      color: booked ? AppColors.slate300
                          : sel    ? AppColors.white
                          : AppColors.navyPrimary,
                    )),
                    const SizedBox(height: 3),
                    Text(booked ? 'Booked' : '30 min', style: TextStyle(
                      fontSize: 11, fontFamily: 'Poppins',
                      color: booked ? AppColors.slate300
                          : sel    ? AppColors.navyChip
                          : AppColors.slate500,
                    )),
                  ]),
                ),
              );
            },
          ),
        const SizedBox(height: 16),
        // Legend
        Row(children: [
          _legend(AppColors.navyButton, 'Selected'),
          const SizedBox(width: 16),
          _legend(AppColors.cardBg, 'Available'),
          const SizedBox(width: 16),
          _legend(AppColors.slate50, 'Booked'),
        ]),
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(children: [
    Container(
      width: 14, height: 14,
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

const Color slate300 = Color(0xFFB0B4C4);
