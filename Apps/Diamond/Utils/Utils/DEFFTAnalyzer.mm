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

#import "DEFFTAnalyzer.h"

#import <tuple>
#import <vector>

#import <Accelerate/Accelerate.h>

#import <DEReportObjC/DEReportObjC.h>

#define MAX_BUFFER_SIZE 16384

void ConvertInt16ToFloat(AVAudioFormat *inputFormat, void *buf, float *outputBuf, size_t capacity);

diamond::audio::DEFFTAnalyzer::DEFFTAnalyzer()
{
  UInt32 log2n = (UInt32)(round(log2(MAX_BUFFER_SIZE)));

  _fftSetup = vDSP_create_fftsetup(log2n, kFFTRadix2);

  Float32 *realp = (Float32 *)calloc(MAX_BUFFER_SIZE / 2, sizeof(Float32));
  Float32 *imagp = (Float32 *)calloc(MAX_BUFFER_SIZE / 2, sizeof(Float32));

  _dspSplitComplex = {
    .realp = realp,
    .imagp = imagp,
  };

  _transferBuffer = (Float32 *)calloc(MAX_BUFFER_SIZE, sizeof(Float32));
  _window = (Float32 *)calloc(MAX_BUFFER_SIZE, sizeof(Float32));

  _workingBuffer = (Float32 *)calloc(MAX_BUFFER_SIZE, sizeof(Float32));
}

diamond::audio::DEFFTAnalyzer::~DEFFTAnalyzer()
{
  clearFFT();

  if (_fftSetup != nullptr) {
    vDSP_destroy_fftsetup(_fftSetup);
    _fftSetup = nullptr;
  }
  if (_dspSplitComplex.realp != nullptr) {
    free(_dspSplitComplex.realp);
    _dspSplitComplex.realp = nullptr;
  }
  if (_dspSplitComplex.imagp != nullptr) {
    free(_dspSplitComplex.imagp);
    _dspSplitComplex.imagp = nullptr;
  }
  if (_window != nullptr) {
    free(_window);
    _window = nullptr;
  }
  if (_transferBuffer != nullptr) {
    free(_transferBuffer);
    _transferBuffer = nullptr;
  }
  if (_workingBuffer != nullptr) {
    free(_workingBuffer);
    _workingBuffer = nullptr;
  }
  if (_flt32OutputBuffer != nullptr) {
    free(_flt32OutputBuffer);
    _flt32OutputBuffer = nullptr;
  }
}

// Magic number taken from Apple's auriotouch sample.
const Float32 kAdjust0DB = 1.5849e-13f;

// A lot of this is loosely based off the auriotouch Apple sample code, it could probably be more optimzied, but this is good enough for now.
void diamond::audio::DEFFTAnalyzer::setupFFT(UInt32 frameCount)
{
  _N = frameCount;
  _N2 = static_cast<UInt32>(floor(frameCount / 2));
  _log2n = (UInt32)(round(log2(_N)));

  outputFFT.resize(_N2, 0.0f);
  _flt32OutputBuffer = (Float32 *)calloc(_N, sizeof(Float32));
}

void diamond::audio::DEFFTAnalyzer::clearFFT()
{
  outputFFT.clear();
}

void diamond::audio::DEFFTAnalyzer::_cleanBuffers()
{
  memset(_flt32OutputBuffer, 0, _N * sizeof(Float32));
  memset(_workingBuffer, 0, MAX_BUFFER_SIZE * sizeof(Float32));
  memset(_transferBuffer, 0, MAX_BUFFER_SIZE * sizeof(Float32));
  memset(_window, 0, MAX_BUFFER_SIZE * sizeof(Float32));
  memset(_dspSplitComplex.realp, 0, (MAX_BUFFER_SIZE / 2) * sizeof(Float32));
  memset(_dspSplitComplex.imagp, 0, (MAX_BUFFER_SIZE / 2) * sizeof(Float32));
}

void ConvertInt16ToFloat(AVAudioFormat *inputFormat, void *buf, Float32 *outputBuf, size_t capacity)
{
  AudioConverterRef converter;

  size_t bytesPerSample = sizeof(Float32);
  AudioStreamBasicDescription outFormat = {};
  outFormat.mFormatID = kAudioFormatLinearPCM;
  outFormat.mFormatFlags = kLinearPCMFormatFlagIsFloat;
  outFormat.mBitsPerChannel = (UInt32)(8 * bytesPerSample);
  outFormat.mFramesPerPacket = 1;
  outFormat.mChannelsPerFrame = 1;
  outFormat.mBytesPerPacket = (UInt32)(bytesPerSample * outFormat.mFramesPerPacket);
  outFormat.mBytesPerFrame = (UInt32)(bytesPerSample * outFormat.mChannelsPerFrame);
  outFormat.mSampleRate = inputFormat.sampleRate;

  const AudioStreamBasicDescription *inFormat = inputFormat.streamDescription;

  UInt32 inSize = (UInt32)(capacity * sizeof(SInt16));
  UInt32 outSize = (UInt32)(capacity * sizeof(Float32));
  if (AudioConverterNew(inFormat, &outFormat, &converter) != noErr) {
    return;
  }
  std::ignore = AudioConverterConvertBuffer(converter, inSize, buf, &outSize, outputBuf);
  AudioConverterDispose(converter);
}

void diamond::audio::DEFFTAnalyzer::performFFTOnBuffer(AVAudioFormat *_Nullable fmt, AVAudioPCMBuffer *buffer)
{
  if (buffer.frameLength != _N) {
    clearFFT();
    setupFFT(buffer.frameLength);
  }

  DECReportMustFixIf(buffer.frameLength > MAX_BUFFER_SIZE,
                     @"The maxiumum buffer size has been exceeded (8192kb). FFT will not work.");
  if (buffer.frameLength > MAX_BUFFER_SIZE) {
    return;
  }

  // This seems needed otherwise we start getting a bunch of NaN values.
  _cleanBuffers();

  // Reduce the range of the FFT (I don't entirely understand this, I just know it eliminates a lot of noise).
  vDSP_hann_window(_window, _N, vDSP_HANN_NORM);

  // Ideally we get the format as Float32 but if we receive it as Int16 we need to convert it to Float32
  if (buffer.int16ChannelData != nullptr && fmt != nil) {
    ConvertInt16ToFloat(fmt, buffer.int16ChannelData[0], _flt32OutputBuffer, buffer.frameLength);
    vDSP_vmul(_flt32OutputBuffer, 1, _window, 1, _transferBuffer, 1, _N);
  } else if (buffer.floatChannelData != nullptr) {
    vDSP_vmul(buffer.floatChannelData[0], 1, _window, 1, _transferBuffer, 1, _N);
  } else {
    return;
  }

  // Copy the current audio buffers into complex and real values.
  vDSP_ctoz((DSPComplex *)_transferBuffer, 2, &_dspSplitComplex, 1, _N2);

  // Compute the FFT.
  vDSP_fft_zrip(_fftSetup, &_dspSplitComplex, 1, _log2n, FFT_FORWARD);

  // Normalize all values so they're within the range of the FFT.
  // 40 was arbitrarily chosen because it seemed nicer for prototypes (1 or 10 is supposed to be used, but the values were way too low).
  Float32 normalizeSettings[1];
  normalizeSettings[0] = (Float32)(40.0 / _N);
  vDSP_vsmul(_dspSplitComplex.realp, 1, normalizeSettings, _dspSplitComplex.realp, 1, _N2);
  vDSP_vsmul(_dspSplitComplex.imagp, 1, normalizeSettings, _dspSplitComplex.imagp, 1, _N2);

  // Zero out the nyquist value.
  _dspSplitComplex.imagp[0] = 0.0;

  // Convert the complex numbers into squared real magnitudes.
  vDSP_zvmags(&_dspSplitComplex, 1, _workingBuffer, 1, _N2);

  // In order to avoid taking log10 of zero, an adjusting factor is added in to make the minimum value equal -128dB
  vDSP_vsadd(_workingBuffer, 1, &kAdjust0DB, _workingBuffer, 1, _N2);

  // Convert the fft data to dB (where 1, is 0dB, this makes it so we don't divide by zero at any point)
  Float32 one = 1;
  vDSP_vdbcon(_workingBuffer, 1, &one, _workingBuffer, 1, _N2, 0);

  // Dump our working buffer into the outputFFT vector.
  outputFFT.assign(&_workingBuffer[0], &_workingBuffer[_N2]);
}
