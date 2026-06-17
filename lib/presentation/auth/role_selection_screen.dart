import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              // Logo
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.balance_rounded, color: AppColors.navyPrimary, size: 44),
              ),
              const SizedBox(height: 20),
              Text('LexConnect', style: AppTextStyles.heading1.copyWith(color: AppColors.white)),
              const SizedBox(height: 8),
              Text('Legal help, at your fingertips',
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyChip)),
              const Spacer(),
              // Role cards
              _RoleCard(
                icon: Icons.person_rounded,
                title: 'I am a Client',
                subtitle: 'Find lawyers & book consultations',
                onTap: () => context.push(RouteNames.clientRegister),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.gavel_rounded,
                title: 'I am a Lawyer',
                subtitle: 'Register & start accepting clients',
                onTap: () => context.push(RouteNames.lawyerRegister),
                isGold: true,
              ),
              const SizedBox(height: 32),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Already have an account? ', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.navyChip)),
                GestureDetector(
                  onTap: () => context.push(RouteNames.login),
                  child: Text('Login', style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.gold, fontWeight: FontWeight.w700,
                  )),
                ),
              ]),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isGold;

  const _RoleCard({
    required this.icon, required this.title,
    required this.subtitle, required this.onTap, this.isGold = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isGold ? AppColors.gold : AppColors.navyButton,
          borderRadius: BorderRadius.circular(16),
          border: isGold ? null : Border.all(color: AppColors.navyLight.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isGold ? AppColors.navyPrimary.withOpacity(0.15) : AppColors.navyChip.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: isGold ? AppColors.navyPrimary : AppColors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppTextStyles.heading4.copyWith(
                color: isGold ? AppColors.navyPrimary : AppColors.white,
              )),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.bodySmall.copyWith(
                color: isGold ? AppColors.navyPrimary.withOpacity(0.7) : AppColors.navyChip,
              )),
            ])),
            Icon(Icons.arrow_forward_ios_rounded, size: 16,
                color: isGold ? AppColors.navyPrimary : AppColors.navyChip),
          ],
        ),
      ),
    );
  }
}
