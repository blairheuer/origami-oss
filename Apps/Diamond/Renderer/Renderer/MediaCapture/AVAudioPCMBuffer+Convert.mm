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

#import "AVAudioPCMBuffer+Convert.h"

#import <DEReportObjC/DEReportObjC.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kAVAudioPCMFormatFloat32String = @"Float32";
static NSString *const kAVAudioPCMFormatFloat64String = @"Float64";
static NSString *const kAVAudioPCMFormatInt16String = @"Int16";
static NSString *const kAVAudioPCMFormatInt32String = @"Int32";
static NSString *const kAVAudioOtherFormatString = @"Other";

@implementation AVAudioPCMBuffer (Convert)

/// Helper that returns the data from the proper channel data from the buffer.
+ (std::unique_ptr<folly::IOBuf>)_rawDataFromBuffer:(AVAudioPCMBuffer *)buffer
{
  if (!buffer) {
    return nullptr;
  }
  switch (buffer.format.commonFormat) {
    case AVAudioPCMFormatInt16: {
      if (buffer.int16ChannelData) {
        void *audioData = (void *)buffer.int16ChannelData[0];
        return folly::IOBuf::copyBuffer(audioData, buffer.frameLength * sizeof(SInt16));
      } else {
        return nullptr;
      }
    }
    case AVAudioPCMFormatInt32: {
      if (buffer.int32ChannelData) {
        void *audioData = (void *)buffer.int32ChannelData[0];
        return folly::IOBuf::copyBuffer(audioData, buffer.frameLength * sizeof(SInt32));
      } else {
        return nullptr;
      }
    }
    case AVAudioPCMFormatFloat32: {
      if (buffer.floatChannelData) {
        void *audioData = (void *)buffer.floatChannelData[0];
        return folly::IOBuf::copyBuffer(audioData, buffer.frameLength * sizeof(Float32));
      } else {
        return nullptr;
      }
    }
    case AVAudioPCMFormatFloat64: {
      if (buffer.floatChannelData) {
        void *audioData = (void *)buffer.floatChannelData[0];
        return folly::IOBuf::copyBuffer(audioData, buffer.frameLength * sizeof(Float64));
      } else {
        return nullptr;
      }
    }
    case AVAudioOtherFormat: {
      return nullptr;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(AVAudioCommonFormat, buffer.format.commonFormat);
  }
}

- (std::unique_ptr<folly::IOBuf>)rawDataWithFormat:(AVAudioFormat *const)format
{
  // If the format is the same, then no conversion is necessary.
  if ([self.format isEqual:format]) {
    return [self.class _rawDataFromBuffer:self];
  }

  AVAudioConverter *const converter = [[AVAudioConverter alloc] initFromFormat:self.format toFormat:format];

  const AVAudioFrameCount capacity =
    ceil(self.frameLength * converter.outputFormat.sampleRate / converter.inputFormat.sampleRate);

  AVAudioPCMBuffer *const outputBuffer =
    [[AVAudioPCMBuffer alloc] initWithPCMFormat:converter.outputFormat
                                  frameCapacity:capacity * (AVAudioFrameCount)converter.outputFormat.channelCount];
  if (!outputBuffer) {
    return nullptr;
  }

  // NOTE: I am not completely sure about this code, but it seems to work. We seem to assume that
  // packets is more than the size of the buffer so we will return it all at once. If there are
  // issues, then focus on this code first.
  AVAudioConverterInputBlock inputBlock =
    ^AVAudioBuffer *(AVAudioPacketCount packets, AVAudioConverterInputStatus *outStatus) {
      *outStatus = AVAudioConverterInputStatus_HaveData;
      return self;
    };
  const AVAudioConverterOutputStatus outputStatus = [converter convertToBuffer:outputBuffer
                                                                         error:nil
                                                            withInputFromBlock:inputBlock];

  if (outputStatus != AVAudioConverterOutputStatus_HaveData) {
    return nullptr;
  }

  return [self.class _rawDataFromBuffer:outputBuffer];
}

- (std::unique_ptr<folly::IOBuf>)rawDataWithCommonFormat:(const AVAudioCommonFormat)commonFormat
                                              sampleRate:(const double)sampleRate
                                                channels:(const AVAudioChannelCount)channels
{
  // Get the input and output format.
  AVAudioFormat *const outputFormat =
    [[AVAudioFormat alloc] initWithCommonFormat:commonFormat
                                     sampleRate:sampleRate
                                       channels:channels
                                    interleaved:YES]; // Always interleave since we're streaming
  if (!outputFormat) {
    return nullptr;
  }

  return [self rawDataWithFormat:outputFormat];
}

+ (NSString *)avAudioCommonFormatToString:(const AVAudioCommonFormat)commonFormat
{
  switch (commonFormat) {
    case AVAudioPCMFormatFloat32:
      return kAVAudioPCMFormatFloat32String;
    case AVAudioPCMFormatFloat64:
      return kAVAudioPCMFormatFloat64String;
    case AVAudioPCMFormatInt16:
      return kAVAudioPCMFormatInt16String;
    case AVAudioPCMFormatInt32:
      return kAVAudioPCMFormatInt32String;
    case AVAudioOtherFormat:
    default:
      return kAVAudioOtherFormatString;
  }
}

+ (AVAudioCommonFormat)stringToAVAudioCommonFormat:(NSString *const)formatString
{
  if ([formatString isEqualToString:kAVAudioPCMFormatFloat32String]) {
    return AVAudioPCMFormatFloat32;
  } else if ([formatString isEqualToString:kAVAudioPCMFormatFloat64String]) {
    return AVAudioPCMFormatFloat64;
  } else if ([formatString isEqualToString:kAVAudioPCMFormatInt16String]) {
    return AVAudioPCMFormatInt16;
  } else if ([formatString isEqualToString:kAVAudioPCMFormatInt32String]) {
    return AVAudioPCMFormatInt32;
  } else {
    return AVAudioOtherFormat;
  }
}

@end

NS_ASSUME_NONNULL_END
