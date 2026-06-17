enum UserRole { client, lawyer, admin }

enum LawyerStatus {
  profileIncomplete,
  pendingVerification,
  approved,
  rejected,
  blocked;

  String get label {
    switch (this) {
      case LawyerStatus.profileIncomplete:   return 'Profile Incomplete';
      case LawyerStatus.pendingVerification: return 'Pending Verification';
      case LawyerStatus.approved:            return 'Approved';
      case LawyerStatus.rejected:            return 'Rejected';
      case LawyerStatus.blocked:             return 'Blocked';
    }
  }
}

enum AppointmentStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  rescheduled;

  String get label {
    switch (this) {
      case AppointmentStatus.pending:      return 'Pending';
      case AppointmentStatus.confirmed:   return 'Confirmed';
      case AppointmentStatus.completed:   return 'Completed';
      case AppointmentStatus.cancelled:   return 'Cancelled';
      case AppointmentStatus.rescheduled: return 'Rescheduled';
    }
  }
}

enum ConsultationType {
  video,
  audio,
  chat;

  String get label {
    switch (this) {
      case ConsultationType.video: return 'Video Call';
      case ConsultationType.audio: return 'Audio Call';
      case ConsultationType.chat:  return 'Chat Consultation';
    }
  }

  String get icon {
    switch (this) {
      case ConsultationType.video: return '📹';
      case ConsultationType.audio: return '📞';
      case ConsultationType.chat:  return '💬';
    }
  }
}

enum MessageType { text, image, file }

enum Gender { male, female, preferNotToSay }
