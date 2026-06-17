import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/enums.dart';

class ConsultationTypeStep extends StatelessWidget {
  final ConsultationType? selected;
  final void Function(ConsultationType) onSelect;
  const ConsultationTypeStep({super.key, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const types = [
      {'type': ConsultationType.video, 'icon': Icons.videocam_rounded,   'title': 'Video Call',         'desc': 'Face-to-face video consultation with screen sharing'},
      {'type': ConsultationType.audio, 'icon': Icons.phone_rounded,       'title': 'Audio Call',         'desc': 'Voice-only consultation, great for quick advice'},
      {'type': ConsultationType.chat,  'icon': Icons.chat_bubble_rounded, 'title': 'Chat Consultation',  'desc': 'Text-based with document & image sharing support'},
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Select Consultation Type', style: AppTextStyles.heading3),
        const SizedBox(height: 6),
        Text('Choose how you want to connect with the lawyer.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
        const SizedBox(height: 24),
        ...types.map((t) {
          final type   = t['type'] as ConsultationType;
          final active = selected == type;
          return GestureDetector(
            onTap: () => onSelect(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: active ? AppColors.navyPrimary : AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: active ? AppColors.navyButton : AppColors.divider,
                    width: active ? 2 : 1),
              ),
              child: Row(children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: active ? AppColors.navyButton : AppColors.slate50,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(t['icon'] as IconData,
                      color: active ? AppColors.gold : AppColors.navyLight, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t['title'] as String, style: AppTextStyles.heading4.copyWith(
                      color: active ? AppColors.white : AppColors.slate900)),
                  const SizedBox(height: 3),
                  Text(t['desc'] as String, style: AppTextStyles.bodySmall.copyWith(
                      color: active ? AppColors.navyChip : AppColors.slate500)),
                ])),
                if (active) const Icon(Icons.check_circle_rounded, color: AppColors.gold, size: 22),
              ]),
            ),
          );
        }),
      ],
    );
  }
}
