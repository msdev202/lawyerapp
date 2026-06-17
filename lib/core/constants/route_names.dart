class RouteNames {
  RouteNames._();

  // Auth
  static const String roleSelection     = '/';
  static const String login             = '/login';
  static const String clientRegister    = '/register/client';
  static const String lawyerRegister    = '/register/lawyer';
  static const String otpVerify         = '/otp';
  static const String forgotPassword    = '/forgot-password';

  // Client shell
  static const String clientShell       = '/client';
  static const String clientHome        = '/client/home';
  static const String clientServices    = '/client/services';
  static const String clientChats       = '/client/chats';
  static const String clientProfile     = '/client/profile';

  // Client detail
  static const String lawyerList        = '/client/lawyers';
  static const String lawyerProfileView = '/client/lawyer/:id';
  static const String booking           = '/client/booking/:lawyerId';
  static const String bookingConfirmed  = '/client/booking/confirmed';
  static const String chatDetail        = '/client/chat/:roomId';
  static const String appointments      = '/client/appointments';
  static const String videoCall         = '/call/:roomId';

  // Lawyer shell
  static const String lawyerShell        = '/lawyer';
  static const String lawyerHome         = '/lawyer/home';
  static const String lawyerClients      = '/lawyer/clients';
  static const String lawyerAppointments = '/lawyer/appointments';
  static const String lawyerProfile      = '/lawyer/profile';

  // Lawyer detail
  static const String profileComplete   = '/lawyer/complete-profile';
  static const String lawyerPending     = '/lawyer/pending';
  static const String lawyerRejected    = '/lawyer/rejected';
  static const String lawyerChatDetail  = '/lawyer/chat/:roomId';

  // Admin shell
  static const String adminShell        = '/admin';
  static const String adminDashboard    = '/admin/dashboard';
  static const String adminVerification = '/admin/verification';
  static const String adminUsers        = '/admin/users';
  static const String adminAppointments = '/admin/appointments';
  static const String adminReports      = '/admin/reports';
}
