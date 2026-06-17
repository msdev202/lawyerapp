class Validators {
  Validators._();

  static String? phone(String? value) {
    if (value == null || value.isEmpty) return 'Phone number is required';
    final clean = value.replaceAll(' ', '').replaceAll('-', '');
    if (!RegExp(r'^\d{10}$').hasMatch(clean)) return 'Enter a valid 10-digit number';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) return null; // optional by default
    if (!RegExp(r'^[\w.-]+@[\w.-]+\.\w+$').hasMatch(value)) return 'Enter a valid email';
    return null;
  }

  static String? requiredEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    return email(value);
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'At least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(value)) return 'Include at least 1 uppercase letter';
    if (!RegExp(r'[0-9]').hasMatch(value)) return 'Include at least 1 number';
    return null;
  }

  static String? Function(String?) confirmPassword(String password) {
    return (String? value) {
      if (value == null || value.isEmpty) return 'Please confirm your password';
      if (value != password) return 'Passwords do not match';
      return null;
    };
  }

  static String? pincode(String? value) {
    if (value == null || value.isEmpty) return 'Pincode is required';
    if (!RegExp(r'^\d{6}$').hasMatch(value)) return 'Enter a valid 6-digit pincode';
    return null;
  }

  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  static String? otp(String? value) {
    if (value == null || value.isEmpty) return 'OTP is required';
    if (value.length < 6) return 'Enter the complete 6-digit OTP';
    return null;
  }

  static String? barCouncilNo(String? value) {
    if (value == null || value.trim().isEmpty) return 'Bar Council number is required';
    return null;
  }

  static String? experience(String? value) {
    if (value == null || value.isEmpty) return 'Years of experience is required';
    final n = int.tryParse(value);
    if (n == null || n < 0 || n > 60) return 'Enter a valid number of years';
    return null;
  }

  static String? fee(String? value) {
    if (value == null || value.isEmpty) return 'Consultation fee is required';
    final n = double.tryParse(value);
    if (n == null || n <= 0) return 'Enter a valid fee amount';
    return null;
  }

  static String? maxBookings(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    final n = int.tryParse(value);
    if (n == null || n < 1 || n > 50) return 'Enter a number between 1 and 50';
    return null;
  }
}
