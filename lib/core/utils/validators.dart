class Validators {
  Validators._();

  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your name';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (value.trim().length > 30) {
      return 'Name is too long';
    }
    final validName = RegExp(r"^[a-zA-Z\s'.-]+$");
    if (!validName.hasMatch(value.trim())) {
      return 'Name can only contain letters';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    final validEmail = RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
    );
    if (!validEmail.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your mobile number';
    }
    final digits = value.trim();
    if (digits.length != 10) {
      return 'Mobile number must be 10 digits';
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits)) {
      return 'Enter a valid mobile number';
    }
    // reject numbers like 9999999999 / 1234567890
    if (RegExp(r'^(\d)\1{9}$').hasMatch(digits)) {
      return 'Enter a valid mobile number';
    }
    return null;
  }


  static bool isValidPhone(String value) => phone(value) == null;
  static String? otp(String? value, {int length = 4}) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter the OTP';
    }
    if (value.trim().length != length) {
      return 'Enter the $length-digit OTP';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value.trim())) {
      return 'OTP must contain only numbers';
    }
    return null;
  }

  static String? dateOfBirth(DateTime? dob, {int minAge = 18}) {
    if (dob == null) return 'Please select your date of birth';
    final today = DateTime.now();
    int age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    if (age < minAge) {
      return 'You must be at least $minAge years old to use this app';
    }
    if (age > 100) {
      return 'Please enter a valid date of birth';
    }
    return null;
  }

  static String? bio(String? value, {int maxLength = 500}) {
    if (value != null && value.length > maxLength) {
      return 'Bio must be under $maxLength characters';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 8}) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Add at least one uppercase letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Add at least one number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }
}
