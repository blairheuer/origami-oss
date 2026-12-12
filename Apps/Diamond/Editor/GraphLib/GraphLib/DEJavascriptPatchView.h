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

#import <Utils/DDefines.h>

#import "DEDefaultPatchView.h"

NS_ASSUME_NONNULL_BEGIN

/// Specialized patch view for JavaScript (Patch Builder) patches.
/// Adds an animated bird indicator in the title bar when an AI copilot request is in flight.
@interface DEJavascriptPatchView : DEDefaultPatchView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

/// When YES, shows a small animated bird indicator in the right side of the title bar
/// to indicate that an AI copilot request is in flight for this patch.
@property (nonatomic, assign) BOOL isProcessingAIRequest;

@end

NS_ASSUME_NONNULL_END
