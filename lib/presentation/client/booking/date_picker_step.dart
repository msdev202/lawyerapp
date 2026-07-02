import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';

class DatePickerStep extends StatefulWidget {
  final LawyerModel lawyer;
  final DateTime? selected;
  final void Function(DateTime) onSelect;
  const DatePickerStep({super.key, required this.lawyer, required this.selected, required this.onSelect});

  @override
  State<DatePickerStep> createState() => _DatePickerStepState();
}

class _DatePickerStepState extends State<DatePickerStep> {
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    _focusedMonth = DateTime.now();
  }

  bool _isWorkingDay(DateTime day) {
    // Full names from API: Monday, Tuesday, Wednesday, Thursday, Friday, Saturday, Sunday
    // weekday: Mon=1, Tue=2, Wed=3, Thu=4, Fri=5, Sat=6, Sun=7
    const map = {
      'Monday': 1, 'Tuesday': 2, 'Wednesday': 3, 'Thursday': 4,
      'Friday': 5, 'Saturday': 6, 'Sunday': 7,
      // also support 3-letter abbreviations just in case
      'Mon': 1, 'Tue': 2, 'Wed': 3, 'Thu': 4, 'Fri': 5, 'Sat': 6, 'Sun': 7,
    };
    return widget.lawyer.workingDays.any((d) => map[d] == day.weekday);
  }

  bool _isPast(DateTime day) {
    final today = DateTime.now();
    return day.isBefore(DateTime(today.year, today.month, today.day));
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstDay  = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startPad  = firstDay.weekday - 1; // Mon=0
    final total     = startPad + daysInMonth;
    final rows      = (total / 7).ceil();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Select Date', style: AppTextStyles.heading3),
        const SizedBox(height: 4),
        Text('Available days are highlighted',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(
                onPressed: () => setState(() =>
                _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded, color: AppColors.navyButton),
              ),
              Text('${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                  style: AppTextStyles.heading4),
              IconButton(
                onPressed: () => setState(() =>
                _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded, color: AppColors.navyButton),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: ['M','T','W','T','F','S','S'].map((d) => Expanded(
              child: Center(child: Text(d,
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700))),
            )).toList()),
            const SizedBox(height: 8),
            ...List.generate(rows, (row) => Row(
              children: List.generate(7, (col) {
                final idx    = row * 7 + col;
                final dayNum = idx - startPad + 1;
                if (idx < startPad || dayNum > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 40));
                }
                final date    = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
                final working = _isWorkingDay(date);
                final past    = _isPast(date);
                final sel     = widget.selected != null &&
                    DateUtils.isSameDay(widget.selected!, date);
                final enabled = working && !past;

                return Expanded(child: GestureDetector(
                  onTap: enabled ? () => widget.onSelect(date) : null,
                  child: Container(
                    height: 40, margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.navyButton
                          : enabled ? AppColors.successLight
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: DateUtils.isSameDay(date, today)
                          ? Border.all(color: AppColors.navyButton, width: 1.5) : null,
                    ),
                    child: Center(child: Text('$dayNum', style: TextStyle(
                      fontSize: 13, fontFamily: 'Poppins',
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                      color: sel ? AppColors.white
                          : past ? AppColors.slate200
                          : enabled ? AppColors.success
                          : AppColors.slate300,
                    ))),
                  ),
                ));
              }),
            )),
          ]),
        ),
        const SizedBox(height: 16),

        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _legend(AppColors.successLight, 'Available'),
          const SizedBox(width: 16),
          _legend(AppColors.navyButton, 'Selected'),
          const SizedBox(width: 16),
          _legend(AppColors.slate50, 'Unavailable'),
        ]),

        if (widget.selected != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.navyChip,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              const Icon(Icons.calendar_today_rounded, color: AppColors.navyButton, size: 18),
              const SizedBox(width: 10),
              Text('Selected: ${Helpers.formatDate(widget.selected!)}',
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.navyButton, fontWeight: FontWeight.w700)),
            ]),
          ),
        ],
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(children: [
    Container(width: 14, height: 14,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
    const SizedBox(width: 6),
    Text(label, style: AppTextStyles.caption),
  ]);

  String _monthName(int m) => const [
    'January','February','March','April','May','June',
    'July','August','September','October','November','December',
  ][m - 1];
}