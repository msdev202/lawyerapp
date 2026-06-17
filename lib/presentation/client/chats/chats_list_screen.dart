import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/enums.dart';
import '../../../providers/appointment_provider.dart';

class ChatsListScreen extends ConsumerWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only confirmed/completed appointments unlock chat
    final activeAppointments = ref.watch(appointmentProvider).appointments
        .where((a) => a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.completed)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chats'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: activeAppointments.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.chat_bubble_outline_rounded, size: 64, color: AppColors.slate200),
        const SizedBox(height: 16),
        Text('No active chats', style: AppTextStyles.heading4.copyWith(color: AppColors.slate500)),
        const SizedBox(height: 8),
        Text('Book a consultation to start chatting\nwith a lawyer.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate500)),
      ]))
          : ListView.separated(
        itemCount: activeAppointments.length,
        separatorBuilder: (_, __) => const Divider(height: 0, indent: 80),
        itemBuilder: (_, i) {
          final apt = activeAppointments[i];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Stack(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.navyChip,
                backgroundImage: apt.lawyerPhotoUrl != null
                    ? NetworkImage(apt.lawyerPhotoUrl!) : null,
                child: apt.lawyerPhotoUrl == null
                    ? Text(Helpers.initials(apt.lawyerName),
                    style: const TextStyle(
                        color: AppColors.navyLight, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))
                    : null,
              ),
              Positioned(right: 0, bottom: 0,
                  child: Container(
                    width: 12, height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 1.5),
                    ),
                  )),
            ]),
            title: Text(apt.lawyerName, style: AppTextStyles.heading4.copyWith(fontSize: 15)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 2),
              Text(
                'Tap to start chatting',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate500),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.infoLight, borderRadius: BorderRadius.circular(4)),
                child: Text(apt.consultationType.label,
                    style: AppTextStyles.caption.copyWith(color: AppColors.info)),
              ),
            ]),
            trailing: Text(Helpers.timeAgo(apt.appointmentDate),
                style: AppTextStyles.caption.copyWith(color: AppColors.slate500)),
            onTap: () => context.push('/client/chat/${apt.roomId ?? apt.id}'),
          );
        },
      ),
    );
  }
}
