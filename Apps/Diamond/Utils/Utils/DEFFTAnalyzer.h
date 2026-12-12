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

#import <vector>

#import <AVFoundation/AVFoundation.h>
#import <Accelerate/Accelerate.h>
#import <Foundation/Foundation.h>

namespace diamond::audio {
class DEFFTAnalyzer {
public:
  DEFFTAnalyzer();
  ~DEFFTAnalyzer();

  //! This must be called first before performing any FFT.
  void setupFFT(UInt32 numberOfFrames);
  void clearFFT();

  //! Performs the FFT on the supplied samples and outputs their results to _outputFFT and eqMetering.
  void performFFTOnBuffer(AVAudioFormat *_Nullable fmt, AVAudioPCMBuffer *buffer);

  std::vector<Float32> outputFFT;

private:
  void _cleanBuffers();

  UInt32 _N = 0;
  UInt32 _N2 = 0;
  UInt32 _log2n = 0;
  DSPSplitComplex _dspSplitComplex {.realp = nullptr, .imagp = nullptr};

  FFTSetup _Nullable _fftSetup = nullptr;

  Float32 *_Nullable _transferBuffer = nullptr;
  Float32 *_Nullable _window = nullptr;
  Float32 *_Nullable _workingBuffer = nullptr;
  Float32 *_flt32OutputBuffer = nullptr;
};
} // namespace diamond::audio
