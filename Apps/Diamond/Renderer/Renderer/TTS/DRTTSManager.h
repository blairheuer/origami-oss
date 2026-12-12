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

#include <vector>

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>

#include <diamond/foundation/speech_synthesis_info_generated.h>

NS_ASSUME_NONNULL_BEGIN

/// Callback block type for speech synthesis progress updates.
/// @param indexPath The patch index path identifying the TTS patch instance
/// @param text The text being spoken
/// @param rangeStart The start position of the currently spoken word
/// @param rangeLength The length of the currently spoken word
typedef void (^DRTTSSpeechProgressCallback)(diamond::engine::PatchIndexPath indexPath,
                                            NSString *text,
                                            NSInteger rangeStart,
                                            NSInteger rangeLength);

/// Manages AVSpeechSynthesizer instances for text-to-speech functionality.
/// Each instance of this class manages multiple speech requests from different
/// patch instances, tracking their progress and providing real-time word
/// highlighting information.
@interface DRTTSManager : NSObject <AVSpeechSynthesizerDelegate>

/// Sets the callback to be invoked when speech progress updates occur.
@property (nullable, nonatomic, copy) DRTTSSpeechProgressCallback progressCallback;

/// Processes speech synthesis requests from the engine.
/// @param requests Vector of speech synthesis requests to process
- (void)processRequests:(const std::vector<diamond::engine::SpeechSynthesisRequest> &)requests;

/// Returns the current speech synthesis responses for all active speech.
/// @return Vector of responses containing current word highlighting info
- (std::vector<diamond::engine::SpeechSynthesisResponse>)getResponses;

/// Clears all pending responses after they have been consumed.
- (void)clearResponses;

@end

NS_ASSUME_NONNULL_END
