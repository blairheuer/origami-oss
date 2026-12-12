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

#import "DRTTSManager.h"

#import <Foundation/Foundation.h>

#import <Model/DEPatchIndexPathModel.h>
#import <diamond/foundation/speech_synthesis_language_utils.h>

/// Internal class to track speech state for each patch instance.
@interface DRTTSSpeechState : NSObject

@property (nonatomic, strong) DEPatchIndexPathModel *indexPathModel;
@property (nonatomic, strong) NSString *text;
@property (nonatomic, strong) NSString *languageCode;
@property (nonatomic, strong) AVSpeechSynthesizer *synthesizer;
@property (nonatomic, strong) AVSpeechUtterance *utterance;
@property (nonatomic, assign) NSInteger currentRangeStart;
@property (nonatomic, assign) NSInteger currentRangeLength;
/// The current word/segment being spoken (extracted from full text using the range)
@property (nonatomic, strong) NSString *currentSpokenText;
@property (nonatomic, assign) BOOL isPlaying;
/// Tracks whether speech is currently paused (can be resumed with continueSpeaking)
@property (nonatomic, assign) BOOL isPaused;
@property (nonatomic, assign) BOOL needsReset;
/// Tracks whether speech has completed for the current play session.
/// Prevents re-triggering speech when play is still on after completion.
/// Reset when play is toggled off, reset is triggered, or text changes.
@property (nonatomic, assign) BOOL hasCompleted;

@end

@implementation DRTTSSpeechState
@end

@interface DRTTSManager ()

@property (nonatomic, strong) NSMutableDictionary<DEPatchIndexPathModel *, DRTTSSpeechState *> *speechStates;

@end

@implementation DRTTSManager

- (instancetype)init
{
  if (self = [super init]) {
    _speechStates = [NSMutableDictionary dictionary];
  }
  return self;
}

- (void)processRequests:(const std::vector<diamond::engine::SpeechSynthesisRequest> &)requests
{
  for (const auto &request : requests) {
    DEPatchIndexPathModel *key = [DEPatchIndexPathModel modelWithEnginePatchIndexPath:request.indexPath];
    DRTTSSpeechState *state = self.speechStates[key];

    if (!state) {
      state = [[DRTTSSpeechState alloc] init];
      state.indexPathModel = key;
      state.synthesizer = [[AVSpeechSynthesizer alloc] init];
      state.synthesizer.delegate = self;
      self.speechStates[key] = state;
    }

    // Get language code from request
    std::string langCode = diamond::engine::languageCodeForSpeechSynthesisLanguage(request.language);
    NSString *newLanguageCode = langCode.empty() ? nil : @(langCode.c_str());
    const BOOL languageChanged = (state.languageCode == nil && newLanguageCode != nil) ||
      (state.languageCode != nil && newLanguageCode == nil) ||
      (state.languageCode != nil && newLanguageCode != nil && ![state.languageCode isEqualToString:newLanguageCode]);

    BOOL textChanged = ![state.text isEqualToString:@(request.text.c_str())];
    BOOL shouldPlay = request.play;
    BOOL shouldReset = request.reset;

    // Reset hasCompleted when reset is triggered, text changes, language changes
    // Note: Don't reset hasCompleted when just pausing (play toggled off)
    if (shouldReset || textChanged || languageChanged) {
      [state.synthesizer stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
      state.currentRangeStart = 0;
      state.currentRangeLength = 0;
      state.hasCompleted = NO;
      state.isPlaying = NO;
      state.isPaused = NO;
      state.utterance = nil;
    }

    state.text = @(request.text.c_str());

    state.languageCode = newLanguageCode;

    if (shouldPlay && state.isPaused) {
      // Resume from pause
      [state.synthesizer continueSpeaking];
      state.isPlaying = YES;
      state.isPaused = NO;
    } else if (shouldPlay && !state.isPlaying && !state.hasCompleted && state.text.length > 0) {
      // Start new speech
      AVSpeechUtterance *utterance = [[AVSpeechUtterance alloc] initWithString:state.text];

      // Use language from request, or system default if not specified
      if (state.languageCode.length > 0) {
        utterance.voice = [AVSpeechSynthesisVoice voiceWithLanguage:state.languageCode];
      }
      // If no voice is set, AVSpeechUtterance will use the system default

      utterance.rate = AVSpeechUtteranceDefaultSpeechRate;

      state.utterance = utterance;
      state.isPlaying = YES;
      state.isPaused = NO;

      [state.synthesizer speakUtterance:utterance];
    } else if (!shouldPlay && state.isPlaying) {
      // Pause speech (while actively playing)
      [state.synthesizer pauseSpeakingAtBoundary:AVSpeechBoundaryImmediate];
      state.isPlaying = NO;
      state.isPaused = YES;
    } else if (!shouldPlay && state.hasCompleted) {
      // Play toggled off after speech completed - reset so next play ON starts fresh
      state.hasCompleted = NO;
      state.utterance = nil;
    }
  }
}

- (std::vector<diamond::engine::SpeechSynthesisResponse>)getResponses
{
  std::vector<diamond::engine::SpeechSynthesisResponse> responses;

  for (DEPatchIndexPathModel *key in self.speechStates) {
    DRTTSSpeechState *state = self.speechStates[key];

    diamond::engine::SpeechSynthesisResponse response;
    response.indexPath = [state.indexPathModel enginePatchIndexPath];
    // Return the current spoken word/segment, not the full text
    response.text = state.currentSpokenText ? std::string([state.currentSpokenText UTF8String]) : "";
    response.rangeStart = static_cast<int>(state.currentRangeStart);
    response.rangeLength = static_cast<int>(state.currentRangeLength);

    responses.push_back(response);
  }

  return responses;
}

- (void)clearResponses
{
  // Responses are cleared implicitly by updating state
}

#pragma mark - AVSpeechSynthesizerDelegate

- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer
  willSpeakRangeOfSpeechString:(NSRange)characterRange
                     utterance:(AVSpeechUtterance *)utterance
{
  for (DEPatchIndexPathModel *key in self.speechStates) {
    DRTTSSpeechState *state = self.speechStates[key];
    if (state.synthesizer == synthesizer) {
      state.currentRangeStart = characterRange.location;
      state.currentRangeLength = characterRange.length;

      // Extract the current word/segment being spoken from the full text
      if (state.text && characterRange.location + characterRange.length <= state.text.length) {
        state.currentSpokenText = [state.text substringWithRange:characterRange];
      } else {
        state.currentSpokenText = @"";
      }

      if (self.progressCallback) {
        self.progressCallback([state.indexPathModel enginePatchIndexPath],
                              state.currentSpokenText,
                              state.currentRangeStart,
                              state.currentRangeLength);
      }
      break;
    }
  }
}

- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didFinishSpeechUtterance:(AVSpeechUtterance *)utterance
{
  for (DEPatchIndexPathModel *key in self.speechStates) {
    DRTTSSpeechState *state = self.speechStates[key];
    if (state.synthesizer == synthesizer) {
      state.isPlaying = NO;
      state.hasCompleted = YES; // Mark as completed to prevent looping
      state.currentRangeStart = 0;
      state.currentRangeLength = 0;
      state.currentSpokenText = @""; // Clear the current spoken text
      break;
    }
  }
}

- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didCancelSpeechUtterance:(AVSpeechUtterance *)utterance
{
  for (DEPatchIndexPathModel *key in self.speechStates) {
    DRTTSSpeechState *state = self.speechStates[key];
    if (state.synthesizer == synthesizer) {
      state.isPlaying = NO;
      state.currentRangeStart = 0;
      state.currentRangeLength = 0;
      break;
    }
  }
}

@end
