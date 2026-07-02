import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../data/models/lawyer_model.dart';
import 'star_rating.dart';

class LawyerCard extends StatelessWidget {
  final LawyerModel lawyer;
  final bool horizontal;

  const LawyerCard({super.key, required this.lawyer, this.horizontal = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/client/lawyer/${lawyer.id}'),
      child: Container(
        width: horizontal ? 200 : double.infinity,
        margin: EdgeInsets.only(
          right: horizontal ? 12 : 0,
          bottom: horizontal ? 0 : 12,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: horizontal ? _horizontal() : _vertical(),
      ),
    );
  }

  Widget _avatar(double radius) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.navyChip,
          backgroundImage: (lawyer.photoUrl != null && lawyer.photoUrl!.isNotEmpty) ? NetworkImage(lawyer.photoUrl!) : null,
          child: lawyer.photoUrl == null
              ? Text(Helpers.initials(lawyer.name),
              style: TextStyle(
                color: AppColors.navyLight, fontSize: radius * 0.7,
                fontWeight: FontWeight.w700, fontFamily: 'Poppins',
              ))
              : null,
        ),
        if (lawyer.isOnline)
          Positioned(
            right: 0, bottom: 0,
            child: Container(
              width: radius * 0.5, height: radius * 0.5,
              decoration: BoxDecoration(
                color: AppColors.success,
                border: Border.all(color: AppColors.white, width: 1.5),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }

  Widget _horizontal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(30),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(lawyer.name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (lawyer.isApproved) const Icon(Icons.verified_rounded, color: AppColors.gold, size: 16),
        ]),
        const SizedBox(height: 4),
        Text(lawyer.caseTypes.isNotEmpty ? lawyer.caseTypes.first : '', style: AppTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        StarRating(rating: lawyer.rating, size: 14),
        const SizedBox(height: 6),
        Text(Helpers.formatFee(lawyer.consultationFee),
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyButton, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _vertical() {
    return Row(
      children: [
        _avatar(28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(lawyer.name, style: AppTextStyles.heading4, maxLines: 1, overflow: TextOverflow.ellipsis)),
              if (lawyer.isApproved) const Icon(Icons.verified_rounded, color: AppColors.gold, size: 18),
            ]),
            const SizedBox(height: 3),
            Text(lawyer.caseTypes.take(2).join(' • '), style: AppTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 5),
            Row(children: [
              StarRating(rating: lawyer.rating, size: 14),
              const SizedBox(width: 6),
              Text('(${lawyer.reviewCount})', style: AppTextStyles.bodySmall),
              const Spacer(),
              Text(Helpers.experienceText(lawyer.yearsOfExperience), style: AppTextStyles.bodySmall),
            ]),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(Helpers.formatFee(lawyer.consultationFee),
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyButton, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('per session', style: AppTextStyles.caption),
        ]),
      ],
    );
  }
}