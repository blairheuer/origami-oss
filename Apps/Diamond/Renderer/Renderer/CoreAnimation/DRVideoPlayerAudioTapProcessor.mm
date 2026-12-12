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

#import "DRVideoPlayerAudioTapProcessor.h"

#import <iostream>
#import <vector>

#import <AVFoundation/AVFoundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DEFFTAnalyzer.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

static void *DRVideoPlayerAudioTapProcessorObserverContext = &DRVideoPlayerAudioTapProcessorObserverContext;

// This struct is used to pass along data between the MTAudioProcessingTap callbacks.
typedef struct DRVideoPlayerAudioProcessorContext {
  Boolean supportedTapProcessingFormat;
  Boolean isNonInterleaved;
  Float64 sampleRate;
  AudioUnit audioUnit;
  Float64 sampleCount;
  float numberOfChannels;
  AudioBufferList *bufferList;
  AVAudioFormat *format;
  AVAudioFrameCount numberOfFrames;
  void *__nullable self;
} DRVideoPlayerAudioProcessorContext;

// MTAudioProcessingTap callbacks.
static void tapInitCallback(MTAudioProcessingTapRef tap, void *clientInfo, void **tapStorageOut);
static void tapFinalizeCallback(MTAudioProcessingTapRef tap);
static void tapPrepareCallback(MTAudioProcessingTapRef tap,
                               CMItemCount maxFrames,
                               const AudioStreamBasicDescription *processingFormat);
static void tapUnprepareCallback(MTAudioProcessingTapRef tap);
static void tapProcessCallback(MTAudioProcessingTapRef tap,
                               CMItemCount numberFrames,
                               MTAudioProcessingTapFlags flags,
                               AudioBufferList *bufferListInOut,
                               CMItemCount *numberFramesOut,
                               MTAudioProcessingTapFlags *flagsOut);

// Audio Unit callbacks.
static OSStatus AU_RenderCallback(void *inRefCon,
                                  AudioUnitRenderActionFlags *ioActionFlags,
                                  const AudioTimeStamp *inTimeStamp,
                                  UInt32 inBusNumber,
                                  UInt32 inNumberFrames,
                                  AudioBufferList *ioData);

using namespace diamond::audio;

@implementation DRVideoPlayerAudioTapProcessor {
  AVPlayer *_player;
  AVAudioMix *_audioMix;
  std::unique_ptr<DEFFTAnalyzer> _fftAnalyzer;
}

- (instancetype)initWithPlayer:(AVPlayer *)player
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _player = player;
  _meteringEnabled = NO;
  _fftAnalyzer = std::make_unique<DEFFTAnalyzer>();

  [self startObservation];

  return self;
}

- (void)startObservation
{
  [_player addObserver:self
            forKeyPath:@"status"
               options:NSKeyValueObservingOptionInitial | NSKeyValueObservingOptionNew
               context:DRVideoPlayerAudioTapProcessorObserverContext];
}

#pragma mark - Key Value Observing

- (void)observeValueForKeyPath:(nullable NSString *)path
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary *)change
                       context:(nullable void *)context
{
  if (context == DRVideoPlayerAudioTapProcessorObserverContext) {
    AVPlayerStatus status = (AVPlayerStatus)[[change objectForKey:NSKeyValueChangeNewKey] integerValue];
    if (AVPlayerStatusReadyToPlay == status) {
      [self setupMixer];
      if (_meteringEnabled) {
        [self startMetering];
      }
    }
  } else {
    [super observeValueForKeyPath:path ofObject:object change:change context:context];
  }
}

- (void)dealloc
{
  [_player removeObserver:self forKeyPath:@"status"];
  self.meteringEnabled = NO;

  // Clear pointer back to this object, if one exists on the AVAudioMix.
  if (_audioMix) {
    if (AVAudioMixInputParameters *inputParameters = _audioMix.inputParameters.firstObject) {
      if (MTAudioProcessingTapRef tap = inputParameters.audioTapProcessor) {
        if (DRVideoPlayerAudioProcessorContext *context =
              (DRVideoPlayerAudioProcessorContext *)MTAudioProcessingTapGetStorage(tap)) {
          context->self = nil;
        }
      }
    }
  }

  _fftAnalyzer.reset();
}

- (AVAudioMix *)_createAudioMixWithAudioTrack:(AVAssetTrack *)audioTrack
{
  AVMutableAudioMix *audioMix = [AVMutableAudioMix audioMix];
  if (!audioMix) {
    DEReportWarning(@"Unable to create Audio Mix");
    return nil;
  }

  AVMutableAudioMixInputParameters *audioMixInputParameters =
    [AVMutableAudioMixInputParameters audioMixInputParametersWithTrack:audioTrack];
  if (!audioMixInputParameters) {
    DEReportWarning(@"Unable to create AudioMixInput");
    return nil;
  }

  MTAudioProcessingTapCallbacks callbacks;

  callbacks.version = kMTAudioProcessingTapCallbacksVersion_0;
  callbacks.clientInfo = (__bridge void *)self;
  callbacks.init = tapInitCallback;
  callbacks.finalize = tapFinalizeCallback;
  callbacks.prepare = tapPrepareCallback;
  callbacks.unprepare = tapUnprepareCallback;
  callbacks.process = tapProcessCallback;

  MTAudioProcessingTapRef audioProcessingTap;
  if (noErr ==
      MTAudioProcessingTapCreate(
        kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PreEffects, &audioProcessingTap)) {
    audioMixInputParameters.audioTapProcessor = audioProcessingTap;
    CFRelease(audioProcessingTap);
    audioMix.inputParameters = @[ audioMixInputParameters ];
  }

  return audioMix;
}

- (void)setupMixer
{
  // Get the first audio track
  AVAssetTrack *firstAudioAssetTrack = [_player.currentItem.asset tracksWithMediaType:AVMediaTypeAudio].firstObject;
  // If there's no audio track, then we cannot do any audio metering processing so we end here.
  if (!firstAudioAssetTrack) {
    return;
  }

  _audioMix = [self _createAudioMixWithAudioTrack:firstAudioAssetTrack];
}

- (void)setMeteringEnabled:(BOOL)meteringEnabled
{
  DSetterReturnIfSameValue(_meteringEnabled, meteringEnabled);
  _meteringEnabled = meteringEnabled;
  if (meteringEnabled) {
    [self startMetering];
  } else {
    [self stopMetering];
  }
}

- (void)stopMetering
{
  _audioMeteringInfo = std::nullopt;
  _player.currentItem.audioMix = nil;
}

- (void)startMetering
{
  if (_audioMix) {
    _player.currentItem.audioMix = _audioMix;
  }
}

static AVAudioPCMBuffer *_convertAudioBufferListToPCMBuffer(AudioBufferList *list,
                                                            AVAudioFormat *format,
                                                            AVAudioFrameCount capacity,
                                                            UInt32 channels)
{
  AudioBuffer *pBuffer = &list->mBuffers[0];
  AVAudioPCMBuffer *outBuffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:capacity];
  outBuffer.frameLength = pBuffer->mDataByteSize / sizeof(float);
  float *pData = (float *)pBuffer->mData;
  memcpy(outBuffer.floatChannelData[0], pData, pBuffer->mDataByteSize);
  if (channels > 1) {
    memcpy(outBuffer.floatChannelData[1], pData, pBuffer->mDataByteSize);
  }
  return outBuffer;
}

- (void)processAudioBuffer:(nullable AVAudioPCMBuffer *)pcmBuffer
                    format:(AVAudioFormat *)format
            peakPowerLevel:(std::optional<double>)peakPowerLevel
         averagePowerLevel:(std::optional<double>)averagePowerLevel
{
  _audioMeteringInfo = {
    .peakPowerLevel = peakPowerLevel,
    .averagePowerLevel = averagePowerLevel,
  };
  _fftAnalyzer->performFFTOnBuffer(format, pcmBuffer);

  if (!_fftAnalyzer->outputFFT.empty()) {
    _audioMeteringInfo->fftData = std::vector<Float32>(_fftAnalyzer->outputFFT);
  }
}

#pragma mark - MTAudioProcessingTap Callbacks

static void tapInitCallback(MTAudioProcessingTapRef tap, void *clientInfo, void **tapStorageOut)
{
  DRVideoPlayerAudioProcessorContext *context =
    (DRVideoPlayerAudioProcessorContext *)calloc(1, sizeof(DRVideoPlayerAudioProcessorContext));

  // Initialize MTAudioProcessingTap context.
  context->supportedTapProcessingFormat = false;
  context->isNonInterleaved = false;
  context->sampleRate = NAN;
  context->audioUnit = nullptr;
  context->sampleCount = 0.0f;
  context->numberOfChannels = 0.0f;
  context->bufferList = nullptr;
  context->numberOfFrames = 0;
  context->format = nullptr;
  context->self = clientInfo;

  *tapStorageOut = context;
}

static void tapFinalizeCallback(MTAudioProcessingTapRef tap)
{
  DRVideoPlayerAudioProcessorContext *context =
    (DRVideoPlayerAudioProcessorContext *)MTAudioProcessingTapGetStorage(tap);

  // Clear MTAudioProcessingTap context.
  context->self = nullptr;
  free(context);
}

static void tapPrepareCallback(MTAudioProcessingTapRef tap,
                               CMItemCount maxFrames,
                               const AudioStreamBasicDescription *processingFormat)
{
  DRVideoPlayerAudioProcessorContext *context =
    (DRVideoPlayerAudioProcessorContext *)MTAudioProcessingTapGetStorage(tap);

  // Only set two channels... I don't know how to handle more, on iOS seems like consistently only gets 2 channels in processingFormat
  // but on macOS I often get 6.
  context->format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:processingFormat->mSampleRate channels:2];

  context->sampleRate = processingFormat->mSampleRate;

  // Currently we only support linearPCM Float
  context->supportedTapProcessingFormat = ((processingFormat->mFormatID == kAudioFormatLinearPCM) &&
                                           (processingFormat->mFormatFlags & kAudioFormatFlagIsFloat));
  context->isNonInterleaved = (processingFormat->mFormatFlags & kAudioFormatFlagIsNonInterleaved);

  // Create Audio Unit to gather the metering values
  AudioUnit audioUnit;

  AudioComponentDescription audioComponentDescription;
  audioComponentDescription.componentType = kAudioUnitType_Mixer;
  audioComponentDescription.componentSubType = kAudioUnitSubType_MultiChannelMixer;
  audioComponentDescription.componentManufacturer = kAudioUnitManufacturer_Apple;
  audioComponentDescription.componentFlags = 0;
  audioComponentDescription.componentFlagsMask = 0;

  AudioComponent audioComponent = AudioComponentFindNext(nullptr, &audioComponentDescription);

  if (nullptr == audioComponent) {
    DECReportWarning(@"Cannot find audio component");
    return;
  }

  if (noErr != AudioComponentInstanceNew(audioComponent, &audioUnit)) {
    DECReportWarning(@"Cannot create instance of audio component");
    return;
  }

  if (noErr !=
      AudioUnitSetProperty(audioUnit,
                           kAudioUnitProperty_StreamFormat,
                           kAudioUnitScope_Input,
                           0,
                           processingFormat,
                           sizeof(AudioStreamBasicDescription))) {
    DECReportWarning(@"Error setting the Input format for the AudioUnit");
    return;
  }

  if (noErr !=
      AudioUnitSetProperty(audioUnit,
                           kAudioUnitProperty_StreamFormat,
                           kAudioUnitScope_Output,
                           0,
                           processingFormat,
                           sizeof(AudioStreamBasicDescription))) {
    DECReportWarning(@"Error setting the Output format for the AudioUnit");
    return;
  }

  if (noErr != AudioUnitSetParameter(audioUnit, kMultiChannelMixerParam_Volume, kAudioUnitScope_Input, 0, 1.0, 0)) {
    DECReportWarning(@"Could not set the volume for the AudioUnit");
    return;
  }

  if (noErr != AudioUnitSetParameter(audioUnit, kMultiChannelMixerParam_Volume, kAudioUnitScope_Output, 0, 1.0, 0)) {
    DECReportWarning(@"Could not set the volume for the AudioUnit");
    return;
  }

  AURenderCallbackStruct renderCallbackStruct;
  renderCallbackStruct.inputProc = AU_RenderCallback;
  renderCallbackStruct.inputProcRefCon = (void *)tap;
  if (noErr !=
      AudioUnitSetProperty(audioUnit,
                           kAudioUnitProperty_SetRenderCallback,
                           kAudioUnitScope_Input,
                           0,
                           &renderCallbackStruct,
                           sizeof(AURenderCallbackStruct))) {
    DECReportWarning(@"Failed to set the AudioUnit callback");
    return;
  }

  UInt32 maximumFramesPerSlice = (UInt32)maxFrames;
  if (noErr !=
      AudioUnitSetProperty(audioUnit,
                           kAudioUnitProperty_MaximumFramesPerSlice,
                           kAudioUnitScope_Global,
                           0,
                           &maximumFramesPerSlice,
                           (UInt32)sizeof(UInt32))) {
    DECReportWarning(@"Error setting the maximum frames per slice on AudioUnit");
    return;
  }

  OSStatus status = AudioUnitInitialize(audioUnit);

  if (noErr != status) {
    DECReportWarning(@"Unable to initialize the AudioUnit");
    AudioComponentInstanceDispose(audioUnit);
    audioUnit = nullptr;
  }

  UInt32 enabled = 1;
  status = AudioUnitSetProperty(
    audioUnit, kAudioUnitProperty_MeteringMode, kAudioUnitScope_Output, 0, &enabled, sizeof(enabled));

  // If we can't get the audio metering, enabled for the audio unit there's not much purpose for the audio unit for us, so we need to dispose it/
  if (noErr != status) {
    DECReportWarning(@"Unable to enable audio metering for the AudioUnit");
    AudioComponentInstanceDispose(audioUnit);
    audioUnit = nullptr;
  }

  context->audioUnit = audioUnit;
}

static void tapUnprepareCallback(MTAudioProcessingTapRef tap)
{
  DRVideoPlayerAudioProcessorContext *context =
    (DRVideoPlayerAudioProcessorContext *)MTAudioProcessingTapGetStorage(tap);

  if (context->audioUnit) {
    AudioUnitUninitialize(context->audioUnit);
    AudioComponentInstanceDispose(context->audioUnit);
    context->audioUnit = nullptr;
  }
}

static void tapProcessCallback(MTAudioProcessingTapRef tap,
                               CMItemCount numberFrames,
                               MTAudioProcessingTapFlags flags,
                               AudioBufferList *bufferListInOut,
                               CMItemCount *numberFramesOut,
                               MTAudioProcessingTapFlags *flagsOut)
{
  DRVideoPlayerAudioProcessorContext *context =
    (DRVideoPlayerAudioProcessorContext *)MTAudioProcessingTapGetStorage(tap);

  // Skip processing when format not supported.
  if (!context->supportedTapProcessingFormat) {
    DECReportWarning(@"Unsupported audio format");
    return;
  }

  AudioUnit audioUnit = context->audioUnit;
  if (!audioUnit) {
    DECReportWarning(@"Missing Audio Unit");
    return;
  }

  // We cannot create the PCM buffer without format, it would crash so we cannot continue.
  if (!context->format) {
    DECReportWarning(@"Missing Audio Format");
    return;
  }

  // Confirm we have a valid reference to the processor.
  if (!context->self) {
    DECReportMustFix(@"Missing the objc self instance");
    return;
  }
  DRVideoPlayerAudioTapProcessor *processor = ((__bridge DRVideoPlayerAudioTapProcessor *)context->self);
  if (!processor) {
    DECReportMustFix(@"Missing the objc self instance");
    return;
  }

  std::optional<double> peakPowerLevel = std::nullopt;
  std::optional<double> averagePowerLevel = std::nullopt;

  AudioTimeStamp audioTimeStamp;
  audioTimeStamp.mSampleTime = context->sampleCount;
  audioTimeStamp.mFlags = kAudioTimeStampSampleTimeValid;

  OSStatus status = AudioUnitRender(audioUnit, nullptr, &audioTimeStamp, 0, (UInt32)numberFrames, bufferListInOut);
  if (noErr != status) {
    DECReportWarning(@"AudioUnitRender error %d", (int)status);
    return;
  }

  // Increment sample count for audio unit.
  context->sampleCount += (Float64)numberFrames;

  // Set number of frames out.
  *numberFramesOut = numberFrames;

  AudioUnitParameterValue peakPowerLevelPV;
  AudioUnitParameterValue averagePowerLevelPV;

  if (noErr ==
      AudioUnitGetParameter(
        audioUnit, kMultiChannelMixerParam_PostPeakHoldLevel, kAudioUnitScope_Output, 0, &peakPowerLevelPV)) {
    peakPowerLevel = static_cast<double>(peakPowerLevelPV);
  }

  if (noErr ==
      AudioUnitGetParameter(
        audioUnit, kMultiChannelMixerParam_PostAveragePower, kAudioUnitScope_Output, 0, &averagePowerLevelPV)) {
    averagePowerLevel = static_cast<double>(averagePowerLevelPV);
  }

  UInt32 aCount = bufferListInOut->mNumberBuffers;
  context->numberOfChannels = (float)aCount;

  context->bufferList = bufferListInOut;
  context->numberOfFrames = (AVAudioFrameCount)numberFrames;

  AVAudioPCMBuffer *pcmBuffer =
    _convertAudioBufferListToPCMBuffer(bufferListInOut, context->format, context->numberOfFrames, aCount);

  [processor processAudioBuffer:pcmBuffer
                         format:context->format
                 peakPowerLevel:peakPowerLevel
              averagePowerLevel:averagePowerLevel];
}

#pragma mark - Audio Unit Callbacks

OSStatus AU_RenderCallback(void *inRefCon,
                           AudioUnitRenderActionFlags *ioActionFlags,
                           const AudioTimeStamp *inTimeStamp,
                           UInt32 inBusNumber,
                           UInt32 inNumberFrames,
                           AudioBufferList *ioData)
{
  // Just return audio buffers from MTAudioProcessingTap.
  return MTAudioProcessingTapGetSourceAudio(
    (MTAudioProcessingTapRef)inRefCon, (CMItemCount)inNumberFrames, ioData, nullptr, nullptr, nullptr);
}

@end

NS_ASSUME_NONNULL_END
