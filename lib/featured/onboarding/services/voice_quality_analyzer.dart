import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_nnnoiseless/flutter_nnnoiseless.dart';

enum VoiceQualityIssue {
  none,
  tooQuiet,
  tooNoisy,
  genderMismatch,
}

class VoiceQualityResult {
  final bool isValid;
  final VoiceQualityIssue issue;
  final double noiseFloorDb;
  final double speechPeakDb;
  final double snrDb;
  final double? medianPitchHz;
  final int voicedMs;
  final File? denoisedFile;

  const VoiceQualityResult({
    required this.isValid,
    required this.issue,
    required this.noiseFloorDb,
    required this.speechPeakDb,
    required this.snrDb,
    this.medianPitchHz,
    this.voicedMs = 0,
    this.denoisedFile,
  });
}

/// Analyzes raw 16kHz 16-bit mono PCM WAV recordings for background noise,
/// speech clarity, fundamental frequency (F0) consistency with selected gender,
/// and applies RNNoise neural denoising via [flutter_nnnoiseless].
class VoiceQualityAnalyzer {
  const VoiceQualityAnalyzer._();

  static const int _sampleRate = 16000;
  static const int _frameSize = 480; // 30 ms at 16 kHz
  static const int _minLag = 45; // ~355 Hz
  static const int _maxLag = 228; // ~70 Hz

  /// Validates raw audio quality (noise floor, SNR, gender pitch) and,
  /// if valid, denoises the audio using RNNoise into [outputPath].
  static Future<VoiceQualityResult> denoiseAndValidateWav(
    File inputFile, {
    required String outputPath,
    String? expectedGender,
    int minVoicedMs = 900,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final rawResult = analyzeWavBytes(bytes, expectedGender: expectedGender);
    if (!rawResult.isValid) {
      return rawResult;
    }

    final pcmBytes = _extractPcm16Bytes(bytes);
    if (pcmBytes.isEmpty) {
      return VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.tooQuiet,
        noiseFloorDb: rawResult.noiseFloorDb,
        speechPeakDb: rawResult.speechPeakDb,
        snrDb: rawResult.snrDb,
      );
    }

    final session = await NoiselessSession.create(
      sampleRate: _sampleRate,
      wet: 1.0,
      channels: 1,
    );

    try {
      final denoisedBuilder = BytesBuilder(copy: false);
      var voicedFrames = 0;

      // Process in 3200-byte (100ms) chunks for smooth RNNoise streaming.
      const chunkBytes = 3200;
      for (var offset = 0; offset < pcmBytes.length; offset += chunkBytes) {
        final end = min(offset + chunkBytes, pcmBytes.length);
        final chunk = Uint8List.sublistView(pcmBytes, offset, end);
        final res = await session.process(chunk);
        if (res.audio.isNotEmpty) {
          denoisedBuilder.add(res.audio);
        }
        for (final prob in res.voiceProbabilities) {
          if (prob >= 0.50) voicedFrames++;
        }
      }

      final tail = await session.flush();
      if (tail.isNotEmpty) {
        denoisedBuilder.add(tail);
      }

      final voicedMs = voicedFrames * 10; // Each RNNoise frame is 10 ms.
      if (voicedMs < minVoicedMs) {
        return VoiceQualityResult(
          isValid: false,
          issue: VoiceQualityIssue.tooQuiet,
          noiseFloorDb: rawResult.noiseFloorDb,
          speechPeakDb: rawResult.speechPeakDb,
          snrDb: rawResult.snrDb,
          medianPitchHz: rawResult.medianPitchHz,
          voicedMs: voicedMs,
        );
      }

      final denoisedPcm = denoisedBuilder.toBytes();
      await Noiseless.instance.pcmToWav(
        pcmData: denoisedPcm,
        outputPath: outputPath,
        sampleRate: _sampleRate,
        numChannels: 1,
      );

      return VoiceQualityResult(
        isValid: true,
        issue: VoiceQualityIssue.none,
        noiseFloorDb: rawResult.noiseFloorDb,
        speechPeakDb: rawResult.speechPeakDb,
        snrDb: rawResult.snrDb,
        medianPitchHz: rawResult.medianPitchHz,
        voicedMs: voicedMs,
        denoisedFile: File(outputPath),
      );
    } finally {
      session.dispose();
    }
  }

  static VoiceQualityResult analyzeWavBytes(
    Uint8List bytes, {
    String? expectedGender,
  }) {
    final samples = _extractPcm16Samples(bytes);
    if (samples.length < _frameSize * 4) {
      return const VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.tooQuiet,
        noiseFloorDb: -90,
        speechPeakDb: -90,
        snrDb: 0,
      );
    }

    final frameDbList = <double>[];
    final frameStarts = <int>[];

    for (var start = 0;
        start + _frameSize <= samples.length;
        start += _frameSize) {
      var sumSq = 0.0;
      for (var i = 0; i < _frameSize; i++) {
        final s = samples[start + i];
        sumSq += s * s;
      }
      final rms = sqrt(sumSq / _frameSize);
      final db = 20.0 * (log(rms + 1e-9) / ln10);
      frameDbList.add(db);
      frameStarts.add(start);
    }

    final sortedDb = List<double>.from(frameDbList)..sort();
    final noiseFloorDb = _percentile(sortedDb, 0.15);
    final ambientDb = _percentile(sortedDb, 0.30);
    final speechPeakDb = _percentile(sortedDb, 0.90);
    final snrDb = speechPeakDb - noiseFloorDb;

    if (speechPeakDb < -38.0) {
      return VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.tooQuiet,
        noiseFloorDb: noiseFloorDb,
        speechPeakDb: speechPeakDb,
        snrDb: snrDb,
      );
    }

    if (noiseFloorDb > -36.0 || ambientDb > -31.0 || snrDb < 12.0) {
      return VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.tooNoisy,
        noiseFloorDb: noiseFloorDb,
        speechPeakDb: speechPeakDb,
        snrDb: snrDb,
      );
    }

    final activeThresholdDb = max(-35.0, speechPeakDb - 14.0);
    var activeFrameCount = 0;
    final pitches = <double>[];

    for (var f = 0; f < frameDbList.length; f++) {
      if (frameDbList[f] < activeThresholdDb) continue;
      activeFrameCount++;
      final pitch = _estimateFramePitch(samples, frameStarts[f]);
      if (pitch != null) {
        pitches.add(pitch);
      }
    }

    if (activeFrameCount >= 5 && pitches.length / activeFrameCount < 0.22) {
      return VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.tooNoisy,
        noiseFloorDb: noiseFloorDb,
        speechPeakDb: speechPeakDb,
        snrDb: snrDb,
      );
    }

    double? medianPitchHz;
    if (pitches.length >= 3) {
      pitches.sort();
      medianPitchHz = pitches[pitches.length ~/ 2];
    }

    if (medianPitchHz != null &&
        _isGenderPitchMismatch(expectedGender, medianPitchHz)) {
      return VoiceQualityResult(
        isValid: false,
        issue: VoiceQualityIssue.genderMismatch,
        noiseFloorDb: noiseFloorDb,
        speechPeakDb: speechPeakDb,
        snrDb: snrDb,
        medianPitchHz: medianPitchHz,
      );
    }

    return VoiceQualityResult(
      isValid: true,
      issue: VoiceQualityIssue.none,
      noiseFloorDb: noiseFloorDb,
      speechPeakDb: speechPeakDb,
      snrDb: snrDb,
      medianPitchHz: medianPitchHz,
    );
  }

  static bool _isGenderPitchMismatch(String? gender, double medianPitchHz) {
    if (gender == null) return false;
    final normalized = gender.trim().toLowerCase();
    if (normalized == 'woman' || normalized == 'female') {
      return medianPitchHz < 150.0;
    }
    if (normalized == 'man' || normalized == 'male') {
      return medianPitchHz > 180.0;
    }
    return false;
  }

  static double? _estimateFramePitch(List<double> samples, int start) {
    var bestLag = -1;
    var bestCorr = 0.0;

    for (var lag = _minLag; lag <= _maxLag; lag++) {
      if (start + _frameSize + lag > samples.length) break;
      var num = 0.0;
      var denA = 0.0;
      var denB = 0.0;

      for (var i = 0; i < _frameSize - lag; i++) {
        final a = samples[start + i];
        final b = samples[start + i + lag];
        num += a * b;
        denA += a * a;
        denB += b * b;
      }

      final denom = sqrt(denA * denB);
      if (denom < 1e-8) continue;
      final corr = num / denom;
      if (corr > bestCorr) {
        bestCorr = corr;
        bestLag = lag;
      }
    }

    if (bestLag <= 0 || bestCorr < 0.45) return null;
    return _sampleRate / bestLag;
  }

  static int _findDataOffset(Uint8List bytes) {
    if (bytes.length <= 44) return -1;
    for (var i = 12; i <= bytes.length - 8; i++) {
      if (bytes[i] == 0x64 &&
          bytes[i + 1] == 0x61 &&
          bytes[i + 2] == 0x74 &&
          bytes[i + 3] == 0x61) {
        return i + 8;
      }
    }
    return 44;
  }

  static Uint8List _extractPcm16Bytes(Uint8List bytes) {
    final offset = _findDataOffset(bytes);
    if (offset < 0 || offset >= bytes.length) return Uint8List(0);
    // Ensure even byte count for 16-bit PCM samples.
    final evenEnd = bytes.length - ((bytes.length - offset) % 2);
    if (evenEnd <= offset) return Uint8List(0);
    return Uint8List.sublistView(bytes, offset, evenEnd);
  }

  static List<double> _extractPcm16Samples(Uint8List bytes) {
    final offset = _findDataOffset(bytes);
    if (offset < 0 || offset >= bytes.length) return const [];
    final byteData = ByteData.sublistView(bytes, offset);
    final sampleCount = (bytes.length - offset) ~/ 2;
    final out = List<double>.filled(sampleCount, 0.0);

    for (var i = 0; i < sampleCount; i++) {
      out[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  static double _percentile(List<double> sorted, double p) {
    if (sorted.isEmpty) return -90.0;
    final idx = (p * (sorted.length - 1)).round().clamp(0, sorted.length - 1);
    return sorted[idx];
  }
}
