import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/route_names.dart';

const List<Map<String, dynamic>> allServices = [
  {'name': 'Criminal Law',        'icon': Icons.gavel_rounded,             'color': 0xFFD84040, 'desc': 'Criminal offenses, bail, trials'},
  {'name': 'Family Law',          'icon': Icons.family_restroom_rounded,   'color': 0xFF1876D1, 'desc': 'Marriage, custody, adoption'},
  {'name': 'Divorce Cases',       'icon': Icons.heart_broken_rounded,      'color': 0xFFE07E10, 'desc': 'Mutual & contested divorce'},
  {'name': 'Property Disputes',   'icon': Icons.home_work_rounded,         'color': 0xFF1A9E6B, 'desc': 'Land, flat, inheritance disputes'},
  {'name': 'Civil Litigation',    'icon': Icons.account_balance_rounded,   'color': 0xFF0EA5E9, 'desc': 'Civil suits & disputes'},
  {'name': 'Corporate Law',       'icon': Icons.business_rounded,          'color': 0xFF8B5CF6, 'desc': 'Company, contracts, compliance'},
  {'name': 'Cyber Crime',         'icon': Icons.security_rounded,          'color': 0xFFE07E10, 'desc': 'Online fraud, hacking, privacy'},
  {'name': 'Consumer Complaints', 'icon': Icons.shopping_bag_rounded,      'color': 0xFF0D9488, 'desc': 'Consumer forum cases'},
  {'name': 'Employment Law',      'icon': Icons.work_rounded,              'color': 0xFF6366F1, 'desc': 'Workplace disputes, HR issues'},
  {'name': 'Tax Law',             'icon': Icons.calculate_rounded,         'color': 0xFFB45309, 'desc': 'Income tax, GST, TDS issues'},
  {'name': 'Immigration Law',     'icon': Icons.flight_rounded,            'color': 0xFF0EA5E9, 'desc': 'Visa, OCI, passport matters'},
  {'name': 'Intellectual Property','icon': Icons.lightbulb_rounded,        'color': 0xFFF59E0B, 'desc': 'Trademark, patent, copyright'},
  {'name': 'Banking & Finance',   'icon': Icons.account_balance_wallet_rounded,'color': 0xFF059669,'desc': 'Loan disputes, cheque bounce'},
  {'name': 'Real Estate Law',     'icon': Icons.apartment_rounded,         'color': 0xFF7C3AED, 'desc': 'Builder disputes, RERA'},
  {'name': 'Motor Accident',      'icon': Icons.directions_car_rounded,    'color': 0xFFDC2626, 'desc': 'Insurance claims, compensation'},
];

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Legal Services'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          itemCount: allServices.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (_, i) {
            final s = allServices[i];
            return GestureDetector(
              onTap: () => context.push('${RouteNames.lawyerList}?type=${s['name']}'),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: Color(s['color'] as int).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(s['icon'] as IconData,
                        color: Color(s['color'] as int), size: 22),
                  ),
                  const SizedBox(height: 10),
                  Text(s['name'] as String,
                      style: AppTextStyles.heading4.copyWith(fontSize: 14),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text(s['desc'] as String,
                      style: AppTextStyles.bodySmall,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}
