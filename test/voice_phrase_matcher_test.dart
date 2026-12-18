import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/featured/onboarding/services/voice_phrase_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VoicePhraseMatcher - English', () {
    const prompt = 'Real connections begin with an honest hello on Milanzo.';

    test('accepts exact or near-exact English phrase', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: prompt,
        spoken: 'Real connections begin with an honest hello on Melanzo',
      );
      expect(result.isMatch, isTrue);
    });

    test('declines completely different English sentence', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: prompt,
        spoken: 'Hello how are you doing today my friend',
      );
      expect(result.isMatch, isFalse);
    });

    test('declines incomplete English phrase', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: prompt,
        spoken: 'Real connections',
      );
      expect(result.isMatch, isFalse);
    });
  });

  group('VoicePhraseMatcher - Hindi', () {
    final hindiPrompt = AppStrings.voicePromptsHindi.first;

    test('accepts exact Hindi Devanagari phrase', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: hindiPrompt,
        spoken: 'सच्चे रिश्तों की शुरुआत एक ईमानदार मुस्कान से होती है',
      );
      expect(result.isMatch, isTrue);
    });

    test('declines different Hindi sentence', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: hindiPrompt,
        spoken: 'आज मौसम बहुत अच्छा है और मैं खुश हूँ',
      );
      expect(result.isMatch, isFalse);
    });

    test('declines empty spoken text', () {
      final result = VoicePhraseMatcher.evaluate(
        expected: hindiPrompt,
        spoken: '   ',
      );
      expect(result.isMatch, isFalse);
    });
  });
}
