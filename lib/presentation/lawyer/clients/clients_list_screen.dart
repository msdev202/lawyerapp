import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../providers/appointment_provider.dart';

class ClientsListScreen extends ConsumerWidget {
  const ClientsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentProvider).appointments;
    final booked = appointments
        .where((a) =>
    a.status == AppointmentStatus.confirmed ||
        a.status == AppointmentStatus.completed)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Clients'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.search_rounded), onPressed: () {}),
        ],
      ),
      body: booked.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people_outline_rounded,
                size: 64, color: AppColors.slate200),
            const SizedBox(height: 16),
            Text('No clients yet',
                style: AppTextStyles.heading4
                    .copyWith(color: AppColors.slate500)),
            const SizedBox(height: 8),
            Text(
              'Clients will appear here after\na successful booking.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.slate500),
            ),
          ],
        ),
      )
          : ListView.separated(
        itemCount: booked.length,
        separatorBuilder: (_, __) =>
        const Divider(height: 0, indent: 80),
        itemBuilder: (_, i) {
          final apt = booked[i];

          return ListTile(
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.navyChip,
              child: Text(
                Helpers.initials(apt.clientName),
                style: const TextStyle(
                    color: AppColors.navyLight,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins'),
              ),
            ),
            title: Text(apt.clientName,
                style: AppTextStyles.heading4.copyWith(fontSize: 15)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  '${apt.consultationType.label} • ${Helpers.formatDate(apt.appointmentDate)}',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.slate500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  apt.timeSlot,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: apt.status == AppointmentStatus.completed
                        ? AppColors.successLight
                        : AppColors.goldSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    apt.status == AppointmentStatus.completed
                        ? 'Completed'
                        : 'Confirmed',
                    style: AppTextStyles.caption.copyWith(
                      color: apt.status == AppointmentStatus.completed
                          ? AppColors.success
                          : AppColors.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            onTap: apt.roomId != null
                ? () => context.push('/client/chat/${apt.roomId ?? apt.id}')
                : null,
          );
        },
      ),
    );
  }
}