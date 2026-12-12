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

#include "TTSManagerImpl.h"

#import <Renderer/DRTTSManager.h>

namespace diamond::client::tts::apple {
TTSManagerImpl::TTSManagerImpl()
{
  ttsManager_ = [[DRTTSManager alloc] init];
}

TTSManagerImpl::~TTSManagerImpl()
{
  ttsManager_ = nil;
}

void TTSManagerImpl::setCallback(SpeechSynthesisCallback callback)
{
  if (callback) {
    ttsManager_.progressCallback =
      ^(diamond::engine::PatchIndexPath indexPath, NSString *text, NSInteger rangeStart, NSInteger rangeLength) {
        callback(indexPath,
                 text ? std::string([text UTF8String]) : "",
                 static_cast<int>(rangeStart),
                 static_cast<int>(rangeLength));
      };
  } else {
    ttsManager_.progressCallback = nil;
  }
}

void TTSManagerImpl::processRequests(const std::vector<diamond::engine::SpeechSynthesisRequest> &requests)
{
  [ttsManager_ processRequests:requests];
}

std::vector<diamond::engine::SpeechSynthesisResponse> TTSManagerImpl::getResponses() const
{
  return [ttsManager_ getResponses];
}

void TTSManagerImpl::clearResponses()
{
  [ttsManager_ clearResponses];
}
} // namespace diamond::client::tts::apple
