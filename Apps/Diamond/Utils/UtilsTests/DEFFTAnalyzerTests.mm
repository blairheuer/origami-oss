/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <AVFoundation/AVFoundation.h>
#import <XCTest/XCTest.h>

#import <Utils/DEFFTAnalyzer.h>

using diamond::audio::DEFFTAnalyzer;

#pragma mark - Helpers

/// Creates an AVAudioPCMBuffer with float channel data filled with a sine wave.
static AVAudioPCMBuffer *CreateFloatPCMBuffer(UInt32 frameCount, double frequency, double sampleRate)
{
  AVAudioFormat *format = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32
                                                           sampleRate:sampleRate
                                                             channels:1
                                                          interleaved:NO];
  NSCAssert(format != nil, @"Failed to create AVAudioFormat");
  AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:frameCount];
  NSCAssert(buffer != nil, @"Failed to create AVAudioPCMBuffer");
  buffer.frameLength = frameCount;

  float *channelData = buffer.floatChannelData[0];
  for (UInt32 i = 0; i < frameCount; i++) {
    channelData[i] = (float)sin(2.0 * M_PI * frequency * (double)i / sampleRate);
  }
  return buffer;
}

/// Creates an AVAudioPCMBuffer with float channel data filled with silence (zeros).
static AVAudioPCMBuffer *CreateSilentFloatPCMBuffer(UInt32 frameCount, double sampleRate)
{
  AVAudioFormat *format = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32
                                                           sampleRate:sampleRate
                                                             channels:1
                                                          interleaved:NO];
  NSCAssert(format != nil, @"Failed to create AVAudioFormat");
  AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:frameCount];
  NSCAssert(buffer != nil, @"Failed to create AVAudioPCMBuffer");
  buffer.frameLength = frameCount;

  // Explicitly zero the buffer to ensure silence — AVAudioPCMBuffer does not guarantee zeroed memory.
  memset(buffer.floatChannelData[0], 0, frameCount * sizeof(float));
  return buffer;
}

/// Creates an AVAudioPCMBuffer with Int16 channel data filled with a sine wave.
static AVAudioPCMBuffer *CreateInt16PCMBuffer(UInt32 frameCount, double frequency, double sampleRate)
{
  AVAudioFormat *format = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatInt16
                                                           sampleRate:sampleRate
                                                             channels:1
                                                          interleaved:YES];
  NSCAssert(format != nil, @"Failed to create AVAudioFormat");
  AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:frameCount];
  NSCAssert(buffer != nil, @"Failed to create AVAudioPCMBuffer");
  buffer.frameLength = frameCount;

  int16_t *channelData = buffer.int16ChannelData[0];
  for (UInt32 i = 0; i < frameCount; i++) {
    channelData[i] = (int16_t)(sin(2.0 * M_PI * frequency * (double)i / sampleRate) * INT16_MAX);
  }
  return buffer;
}

@interface DEFFTAnalyzerTests : XCTestCase
@end

@implementation DEFFTAnalyzerTests

#pragma mark - setupFFT

- (void)testSetupFFT_ResizesOutputFFTToHalfFrameCount
{
  DEFFTAnalyzer analyzer;
  analyzer.setupFFT(1024);
  XCTAssertEqual(analyzer.outputFFT.size(), 512u, @"outputFFT should be resized to frameCount/2");
}

#pragma mark - clearFFT

- (void)testClearFFT_EmptiesOutputFFT
{
  DEFFTAnalyzer analyzer;
  analyzer.setupFFT(1024);
  XCTAssertFalse(analyzer.outputFFT.empty(), @"outputFFT should not be empty after setup");

  analyzer.clearFFT();
  XCTAssertTrue(analyzer.outputFFT.empty(), @"outputFFT should be empty after clear");
}

- (void)testClearFFT_WhenAlreadyEmpty_DoesNotCrash
{
  DEFFTAnalyzer analyzer;
  analyzer.clearFFT();
  XCTAssertTrue(analyzer.outputFFT.empty(), @"outputFFT should remain empty");
}

#pragma mark - performFFTOnBuffer with Float Data

- (void)testPerformFFT_WithSineWave_ProducesNonZeroOutput
{
  DEFFTAnalyzer analyzer;
  UInt32 frameCount = 1024;
  double sampleRate = 44100.0;
  double frequency = 440.0;

  AVAudioPCMBuffer *buffer = CreateFloatPCMBuffer(frameCount, frequency, sampleRate);
  analyzer.performFFTOnBuffer(nil, buffer);

  XCTAssertEqual(analyzer.outputFFT.size(), frameCount / 2, @"outputFFT should have frameCount/2 elements");

  // At least some FFT bins should have non-zero values for a sine wave
  BOOL hasNonZero = NO;
  for (Float32 value : analyzer.outputFFT) {
    if (value != 0.0f) {
      hasNonZero = YES;
      break;
    }
  }
  XCTAssertTrue(hasNonZero, @"FFT of a sine wave should produce non-zero output");
}

- (void)testPerformFFT_WithSineWave_PeakIsAtExpectedFrequencyBin
{
  DEFFTAnalyzer analyzer;
  UInt32 frameCount = 4096;
  double sampleRate = 44100.0;
  double frequency = 1000.0;

  AVAudioPCMBuffer *buffer = CreateFloatPCMBuffer(frameCount, frequency, sampleRate);
  analyzer.performFFTOnBuffer(nil, buffer);

  // Find the bin with the maximum magnitude
  size_t peakBin = 0;
  Float32 peakValue = -INFINITY;
  for (size_t i = 1; i < analyzer.outputFFT.size(); i++) {
    if (analyzer.outputFFT[i] > peakValue) {
      peakValue = analyzer.outputFFT[i];
      peakBin = i;
    }
  }

  // Expected bin: frequency * frameCount / sampleRate
  double expectedBin = frequency * (double)frameCount / sampleRate;
  // Allow ±2 bins of tolerance for windowing effects
  XCTAssertEqualWithAccuracy(
    (double)peakBin, expectedBin, 2.0, @"Peak FFT bin should correspond to the input frequency");
}

- (void)testPerformFFT_WithSilence_ProducesVeryLowOutput
{
  DEFFTAnalyzer analyzer;
  UInt32 frameCount = 1024;
  double sampleRate = 44100.0;

  AVAudioPCMBuffer *buffer = CreateSilentFloatPCMBuffer(frameCount, sampleRate);
  analyzer.performFFTOnBuffer(nil, buffer);

  XCTAssertEqual(analyzer.outputFFT.size(), frameCount / 2, @"outputFFT should have frameCount/2 elements");

  // For silence, all FFT values should be very low (near -128 dB floor)
  for (size_t i = 0; i < analyzer.outputFFT.size(); i++) {
    XCTAssertTrue(analyzer.outputFFT[i] < 0.0f,
                  @"FFT of silence should produce negative dB values, got %f at bin %zu",
                  analyzer.outputFFT[i],
                  i);
  }
}

#pragma mark - performFFTOnBuffer with Int16 Data

- (void)testPerformFFT_WithInt16SineWave_ProducesNonZeroOutput
{
  DEFFTAnalyzer analyzer;
  UInt32 frameCount = 1024;
  double sampleRate = 44100.0;
  double frequency = 440.0;

  AVAudioPCMBuffer *buffer = CreateInt16PCMBuffer(frameCount, frequency, sampleRate);
  AVAudioFormat *format = buffer.format;
  analyzer.performFFTOnBuffer(format, buffer);

  XCTAssertEqual(analyzer.outputFFT.size(), frameCount / 2, @"outputFFT should have frameCount/2 elements");

  BOOL hasNonZero = NO;
  for (Float32 value : analyzer.outputFFT) {
    if (value != 0.0f) {
      hasNonZero = YES;
      break;
    }
  }
  XCTAssertTrue(hasNonZero, @"FFT of an int16 sine wave should produce non-zero output");
}

#pragma mark - performFFTOnBuffer Edge Cases

- (void)testPerformFFT_WhenFrameLengthChanges_ReInitializesFFT
{
  DEFFTAnalyzer analyzer;
  double sampleRate = 44100.0;
  double frequency = 440.0;

  // First call with 512 frames
  AVAudioPCMBuffer *buffer1 = CreateFloatPCMBuffer(512, frequency, sampleRate);
  analyzer.performFFTOnBuffer(nil, buffer1);
  XCTAssertEqual(analyzer.outputFFT.size(), 256u, @"outputFFT should be 256 after processing 512 frames");

  // Second call with 1024 frames — should re-setup
  AVAudioPCMBuffer *buffer2 = CreateFloatPCMBuffer(1024, frequency, sampleRate);
  analyzer.performFFTOnBuffer(nil, buffer2);
  XCTAssertEqual(analyzer.outputFFT.size(), 512u, @"outputFFT should be 512 after processing 1024 frames");
}

- (void)testPerformFFT_CalledMultipleTimes_UpdatesOutput
{
  DEFFTAnalyzer analyzer;
  UInt32 frameCount = 1024;
  double sampleRate = 44100.0;

  // First: silence
  AVAudioPCMBuffer *silentBuffer = CreateSilentFloatPCMBuffer(frameCount, sampleRate);
  analyzer.performFFTOnBuffer(nil, silentBuffer);
  std::vector<Float32> silentOutput(analyzer.outputFFT.begin(), analyzer.outputFFT.end());

  // Second: loud sine wave
  AVAudioPCMBuffer *sineBuffer = CreateFloatPCMBuffer(frameCount, 440.0, sampleRate);
  analyzer.performFFTOnBuffer(nil, sineBuffer);
  std::vector<Float32> sineOutput(analyzer.outputFFT.begin(), analyzer.outputFFT.end());

  // The sine wave output should differ from silence output
  BOOL outputsDiffer = NO;
  for (size_t i = 0; i < silentOutput.size(); i++) {
    if (fabs(silentOutput[i] - sineOutput[i]) > 1e-3f) {
      outputsDiffer = YES;
      break;
    }
  }
  XCTAssertTrue(outputsDiffer, @"FFT output should change between silence and sine wave");
}

- (void)testPerformFFT_WithDifferentFrequencies_PeaksAtDifferentBins
{
  UInt32 frameCount = 4096;
  double sampleRate = 44100.0;

  // 500 Hz
  DEFFTAnalyzer analyzer1;
  AVAudioPCMBuffer *buffer500 = CreateFloatPCMBuffer(frameCount, 500.0, sampleRate);
  analyzer1.performFFTOnBuffer(nil, buffer500);

  size_t peakBin500 = 0;
  Float32 peakVal500 = -INFINITY;
  for (size_t i = 1; i < analyzer1.outputFFT.size(); i++) {
    if (analyzer1.outputFFT[i] > peakVal500) {
      peakVal500 = analyzer1.outputFFT[i];
      peakBin500 = i;
    }
  }

  // 2000 Hz
  DEFFTAnalyzer analyzer2;
  AVAudioPCMBuffer *buffer2000 = CreateFloatPCMBuffer(frameCount, 2000.0, sampleRate);
  analyzer2.performFFTOnBuffer(nil, buffer2000);

  size_t peakBin2000 = 0;
  Float32 peakVal2000 = -INFINITY;
  for (size_t i = 1; i < analyzer2.outputFFT.size(); i++) {
    if (analyzer2.outputFFT[i] > peakVal2000) {
      peakVal2000 = analyzer2.outputFFT[i];
      peakBin2000 = i;
    }
  }

  XCTAssertTrue(peakBin2000 > peakBin500,
                @"2000 Hz peak bin (%zu) should be higher than 500 Hz peak bin (%zu)",
                peakBin2000,
                peakBin500);
}

@end
