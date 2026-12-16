class ZodiacSign {
  final String name;
  final String emoji;

  const ZodiacSign(this.name, this.emoji);
}

class ZodiacUtils {
  ZodiacUtils._();

  static int calculateAge(DateTime dob) {
    final today = DateTime.now();
    int age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    return age;
  }

  static ZodiacSign getZodiacSign(DateTime dob) {
    final day = dob.day;
    final month = dob.month;

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return const ZodiacSign('Aries', '♈');
    }
    if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return const ZodiacSign('Taurus', '♉');
    }
    if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return const ZodiacSign('Gemini', '♊');
    }
    if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return const ZodiacSign('Cancer', '♋');
    }
    if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) {
      return const ZodiacSign('Leo', '♌');
    }
    if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return const ZodiacSign('Virgo', '♍');
    }
    if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return const ZodiacSign('Libra', '♎');
    }
    if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return const ZodiacSign('Scorpio', '♏');
    }
    if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return const ZodiacSign('Sagittarius', '♐');
    }
    if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return const ZodiacSign('Capricorn', '♑');
    }
    if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return const ZodiacSign('Aquarius', '♒');
    }
    return const ZodiacSign('Pisces', '♓');
  }
}
