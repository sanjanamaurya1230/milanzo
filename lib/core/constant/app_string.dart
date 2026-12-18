class AppStrings {
  AppStrings._();

  static const String appName = 'Milanzo';
  static const String taglineConnect = 'Connect';
  static const String taglineChat = 'Chat';
  static const String taglineForever = 'Find Your Forever';
  static const String taglineSeparator = '  •  ';

  // ── Auth / Login ──
  static const String loginTitle = 'Find your\nperson';
  static const String loginSubtitle =
      'Enter your mobile number — we\'ll send you a one-time code to get started.';
  static const String mobileNumberLabel = 'Mobile Number';
  static const String mobileNumberHint = '98765 43210';
  static const String countryFlag = '🇮🇳';
  static const String defaultCountryCode = '+91';
  static const String termsPrefix = 'By continuing, you agree to our ';
  static const String termsOfService = 'Terms of Service';
  static const String termsAnd = ' & ';
  static const String privacyPolicy = 'Privacy Policy';
  static const String termsSuffix = '.';
  static const String continueLabel = 'Continue';

  // ── Auth / OTP ──
  static const String otpTitle = 'Enter the code';
  static const String otpSubtitlePrefix = 'We sent a 4-digit code to ';
  static String resendCodeIn(int seconds) =>
      'Resend code in 00:${seconds.toString().padLeft(2, '0')}';
  static const String resendCode = 'Resend Code';
  static const String verifyAndContinue = 'Verify & Continue';

  // ── Explore & Likes ──
  static const String exploreTitle = 'Explore';
  static const String exploreSubtitle =
      'Find people with similar relationship goals';
  static const String exploreErrorRetry = 'Couldn\'t load goals — tap to retry';
  static const String likesTitle = 'Likes';
  static String likesCountLabel(int count) => '$count people liked you';
  static const String seeWhoLikesYou = 'See Who Likes You';
  static const String noLikesTitle = 'No likes yet';
  static const String noLikesBody =
      'Keep swiping — your likes will show up here.';

  // ── Match Celebration ──
  static const String itsAMatch = "It's a Match!";
  static String matchedSubtitle(String name) =>
      'You and $name liked each other.';
  static const String sendAMessage = 'Send a Message';
  static const String keepSwiping = 'Keep Swiping';

  // ── Chat Subscription Gate ──
  static const String chatMatchesLockedHint =
      'Upgrade your plan to see & message matches';
  static const String unlockChatsTitle = 'Unlock Your Chats';
  static const String unlockChatsSubtitle =
      'Get a plan to start chatting with your matches and never miss a connection.';
  static const String viewPlansLabel = 'View Plans';

  // ── Welcome Complete ──
  static const String welcomeCompleteTitle = "You're all set!";
  static const String welcomeCompleteSubtitle =
      'Your profile is live. Real connections\nare waiting on the other side.';
  static const String startExploringLabel = 'Start Exploring';

  // ── Live Selfie Verification ──
  static const String selfieSlotLabel = 'Live Selfie';
  static const String selfieVerifiedLabel = 'Verified';
  static const String selfieVerifyTitle = 'Selfie Verification';
  static const String selfieInstructionsSubtitle =
      'Complete a quick live check to confirm your identity. Your selfie is private and never shown on your profile.';
  static const String selfieInstructionsHeader = 'Before you begin';
  static const String selfieInstructionFaceVisible =
      'Keep your face clearly visible inside the frame.';
  static const String selfieInstructionLookCamera =
      'Look directly at the front camera.';
  static const String selfieInstructionLighting =
      'Maintain proper lighting — avoid harsh shadows.';
  static const String selfieInstructionEyeLevel =
      'Keep your phone steady at eye level.';
  static const String selfieInstructionSmile =
      'Smile naturally when instructed during the check.';
  static const String selfieInstructionNoMask =
      'Avoid masks, sunglasses, or anything covering your face.';
  static const String selfiePrivacyNote =
      'Used only for account verification — not displayed on your public profile.';
  static const String selfieStartVerificationLabel = 'Start Selfie Verification';
  static const String selfieRetakeLabel = 'Retake Selfie';
  static const String selfieVerifiedTitle = 'Selfie Verified!';
  static const String selfieVerifiedBody =
      'Your live selfie passed all checks and will be kept private for verification only.';
  static const String selfieStepAlign =
      'Align your face inside the oval & look straight';
  static const String selfieStepTurnLeft = 'Slowly turn your head left';
  static const String selfieStepTurnRight = 'Slowly turn your head right';
  static const String selfieStepSmile = 'Now smile naturally';
  static const String selfieStepBlink = 'Great! Now blink both eyes naturally';
  static const String selfieStepHoldStill = 'Verified! Hold still, capturing…';
  static const String selfieNoFaceHint =
      'No face detected — center your face in good lighting';
  static const String selfieMultipleFacesHint =
      'Only one face should be in the frame';
  static const String selfieCameraPermissionError =
      'Camera permission is required for live selfie verification.';
  static const String selfieCameraPermissionPermanentError =
      'Camera permission is permanently denied. Please enable it in Settings to continue.';
  static const String selfieCameraInitError =
      'Unable to start camera. Please check your device camera and try again.';
  static const String selfieRetryLabel = 'Try Again';
  static const String grantPermissionLabel = 'Grant Permission';
  static const String openSettingsLabel = 'Open Settings';
  static const String selfieRequiredHint =
      'Please complete Live Selfie verification (1st photo) to continue.';

  // ── Voice Verification ──
  static const String voiceVerifyTitle = 'Voice\nverification 🎙️';
  static const String voiceVerifySubtitle =
      'Choose your preferred language and read the phrase aloud to verify your voice.';
  static const String voiceLanguageLabel = 'Select language';
  static const String voiceLangEnglish = 'English';
  static const String voiceLangHindi = 'हिन्दी (Hindi)';
  static const String voiceInstructionsTitle = 'Speaking tips';
  static const String voiceInstructionNatural =
      'Speak naturally in your normal voice.';
  static const String voiceInstructionClear =
      'Speak clearly in a quiet place.';
  static const String voiceInstructionComplete =
      'Read the complete displayed text from start to finish.';
  static const String voicePromptLabel = 'Read this phrase aloud';
  static const String voiceNewPromptLabel = 'New phrase';
  static const String voiceTapToRecord = 'Tap microphone to start recording';
  static const String voiceRecordingNow = 'Listening… Tap again to stop';
  static const String voiceAnalyzing =
      'Checking liveness & AI anti-spoofing…';
  static const String voiceVerifiedTitle = 'Voice Verified';
  static const String voiceVerifiedBody =
      'Natural human voice confirmed. You can continue.';
  static const String voiceFailedTitle = 'Verification Failed';
  static const String voiceFailedTooShort =
      'Recording was too short or silent. Speak clearly for at least 2 seconds.';
  static const String voiceFailedMismatch =
      'The spoken sentence did not match the phrase above. Please read the exact phrase aloud.';
  static const String voiceFailedNoisy =
      'Too much background noise detected. Please move to a quiet place and try again.';
  static const String voiceFailedGenderMismatch =
      'Voice pitch does not match your selected gender. Please record in your own natural voice.';
  static const String voiceSpeechUnavailable =
      'Speech recognition is not available on this device right now. Please try again.';
  static const String voiceMicPermissionDenied =
      'Microphone permission is required for voice verification.';
  static const String voiceMicPermissionPermanentDenied =
      'Microphone permission is permanently denied. Please enable it in Settings to continue.';
  static const String voiceCheckSpeech = 'Speech & Phrase Match';
  static const String voiceCheckLiveness = 'Human Voice Liveness';
  static const String voiceCheckAntiSpoof = 'AI / Replay Anti-Spoofing';
  static const String voiceRetryLabel = 'Retake';
  static const String voiceReadyToSubmit =
      'Recording ready. Preview your voice or tap Continue.';
  static const List<String> voicePrompts = [
    'Real connections begin with an honest hello on Milanzo.',
    'Good conversations start when two people show up as themselves.',
    'Looking forward to meeting someone genuine and kind nearby.',
    'Every great story begins with a warm smile and a true voice.',
    'Here for real moments, meaningful chats, and authentic matches.',
  ];
  static const List<String> voicePromptsHindi = [
    'सच्चे रिश्तों की शुरुआत एक ईमानदार मुस्कान से होती है।',
    'अच्छी बातचीत तब शुरू होती है जब दो लोग दिल से जुड़ते हैं।',
    'मिलनज़ो पर सच्चे और अच्छे लोगों से मिलने के लिए उत्साहित हूँ।',
    'हर खूबसूरत कहानी की शुरुआत एक प्यारी आवाज़ से होती है।',
    'यहाँ सच्चे पलों और बेहतरीन मुलाकातों की तलाश में हूँ।',
  ];

  static const String safetyTipsHeader = 'Date Safely';
  static const String safetyTipsNextLabel = 'Next';
  static const String safetyTipsDoneLabel = 'Got it';

  static const List<SafetyTip> safetyTips = [
    SafetyTip(
      icon: SafetyTipIcon.verified,
      heading1: 'Verify it\'s really them',
      body1:
      'Look for the verified badge, or ask for a quick video chat '
          'before you meet up in person.',
      heading2: 'Meet in public, first time',
      body2:
      'Pick a public spot for your first date and let a friend know '
          'where you\'ll be.',
    ),
    SafetyTip(
      icon: SafetyTipIcon.money,
      heading1: 'Is it a scam?',
      body1:
      'Be mindful of someone playing on your emotions or claiming '
          'they desperately need money. It\'s okay to say "no."',
      heading2: 'Spot a get-rich-quick scheme',
      body2:
      'If someone promises a big cash-out that sounds too good to be '
          'true – it probably is. Trust your gut.',
    ),
    SafetyTip(
      icon: SafetyTipIcon.phone,
      heading1: 'Take your time, if you want',
      body1:
      'You can always ask someone to get Photo Verified or video '
          'chat first before sharing too much info or meeting up.',
      heading2: 'Unmatch, block, or report',
      body2:
      'If someone crosses a line, tell us. Reports are treated '
          'confidentially. You can also block or unmatch them.',
    ),
  ];

  static const String chatTitle = 'Chat';
  static const String newMatchesLabel = 'New Matches';
  static const String messagesLabel = 'Messages';
  static const String newMatchLikesLabel = '99+ Likes';
  static const String likesYouBadge = 'Likes you';
  static const String yourTurnBadge = 'Your Turn';
  static const String emptyMatchesTitle = 'Get Swiping';
  static const String emptyMatchesBody =
      'When you match with other users they\'ll appear here where you '
      'can send them a message';

  static String searchMatchesLabel(int count) => 'Search $count Matches';

  static const String fetchingTitle = 'Finding people near you';
  static const String fetchingBody =
      'Hang tight while we line up your next matches…';

  static const String swipeErrorTitle = 'Something went wrong';
  static const String swipeErrorBody =
      'We couldn\'t load people nearby. Check your connection and try '
      'again.';
  static const String swipeErrorRetry = 'Try again';

  static const String emptyDeckTitle = 'You\'re all caught up';
  static const String emptyDeckBody = 'Check back later for new people nearby';
  static const String reloadDeckLabel = 'Reload deck';
  static const List<String> swipeFilterTabs = ['Double Date', 'Astrology'];
}

enum SafetyTipIcon { verified, money, phone }

class SafetyTip {
  final SafetyTipIcon icon;
  final String heading1;
  final String body1;
  final String heading2;
  final String body2;

  const SafetyTip({
    required this.icon,
    required this.heading1,
    required this.body1,
    required this.heading2,
    required this.body2,
  });
}