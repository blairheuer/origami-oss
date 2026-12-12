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
#import <Foundation/Foundation.h>

#import <folly/io/IOBuf.h>

NS_ASSUME_NONNULL_BEGIN

@interface AVAudioPCMBuffer (Convert)

/**
 This takes in the format that we want the raw data to be in and will perform a
 conversion from the current format to that format, if necessary and then return
 the raw data for the buffer.
 */
- (std::unique_ptr<folly::IOBuf>)rawDataWithFormat:(AVAudioFormat *const)format;

/**
 This takes in the common format, sample rate, and number of channels that we want
 the raw data to be in and will perform a conversion from the current format to those,
 if necessary and then return the raw data for the buffer.
 */
- (std::unique_ptr<folly::IOBuf>)rawDataWithCommonFormat:(const AVAudioCommonFormat)commonFormat
                                              sampleRate:(const double)sampleRate
                                                channels:(const AVAudioChannelCount)channels;

/// Returns our NSString representation for the AVAudioCommonFormat.
+ (NSString *)avAudioCommonFormatToString:(const AVAudioCommonFormat)commonFormat;

/// Returns the AVAudioCommonFormat for our NSString representation.
+ (AVAudioCommonFormat)stringToAVAudioCommonFormat:(NSString *const)formatString;

@end

NS_ASSUME_NONNULL_END
