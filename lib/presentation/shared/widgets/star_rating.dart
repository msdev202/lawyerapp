import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final bool showNumber;

  const StarRating({super.key, required this.rating, this.size = 16, this.showNumber = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          if (i < rating.floor()) {
            return Icon(Icons.star_rounded, color: AppColors.goldLight, size: size);
          } else if (i < rating) {
            return Icon(Icons.star_half_rounded, color: AppColors.goldLight, size: size);
          }
          return Icon(Icons.star_outline_rounded, color: AppColors.slate200, size: size);
        }),
        if (showNumber) ...[
          const SizedBox(width: 4),
          Text(rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: size - 2, fontWeight: FontWeight.w600,
              color: AppColors.slate900, fontFamily: 'Poppins',
            ),
          ),
        ]
      ],
    );
  }
}
