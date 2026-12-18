/// High-level screen phases for the selfie verification flow.
enum SelfiePhase { instructions, scanning, verified }

/// Guided liveness steps during live camera face detection.
enum SelfieLivenessStep {
  alignStraight,
  turnLeft,
  turnRight,
  smile,
  blink,
  captured,
}
