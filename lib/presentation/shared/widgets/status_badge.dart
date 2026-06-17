import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/enums.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const StatusBadge({super.key, required this.label, required this.bgColor, required this.textColor});

  factory StatusBadge.fromLawyerStatus(LawyerStatus status) {
    switch (status) {
      case LawyerStatus.approved:            return StatusBadge(label: status.label, bgColor: AppColors.successLight, textColor: AppColors.success);
      case LawyerStatus.pendingVerification: return StatusBadge(label: status.label, bgColor: AppColors.warningLight, textColor: AppColors.warning);
      case LawyerStatus.rejected:            return StatusBadge(label: status.label, bgColor: AppColors.dangerLight,  textColor: AppColors.danger);
      case LawyerStatus.blocked:             return StatusBadge(label: status.label, bgColor: AppColors.dangerLight,  textColor: AppColors.danger);
      default:                               return StatusBadge(label: status.label, bgColor: AppColors.slate50,      textColor: AppColors.slate500);
    }
  }

  factory StatusBadge.fromAppointmentStatus(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.confirmed:   return StatusBadge(label: status.label, bgColor: AppColors.successLight, textColor: AppColors.success);
      case AppointmentStatus.completed:   return StatusBadge(label: status.label, bgColor: AppColors.infoLight,    textColor: AppColors.info);
      case AppointmentStatus.cancelled:   return StatusBadge(label: status.label, bgColor: AppColors.dangerLight,  textColor: AppColors.danger);
      case AppointmentStatus.rescheduled: return StatusBadge(label: status.label, bgColor: AppColors.infoLight,    textColor: AppColors.info);
      default:                            return StatusBadge(label: status.label, bgColor: AppColors.warningLight,  textColor: AppColors.warning);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w600,
        color: textColor, fontFamily: 'Poppins',
      )),
    );
  }
}
