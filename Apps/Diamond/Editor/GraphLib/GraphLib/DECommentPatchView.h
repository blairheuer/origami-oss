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

#ifndef DE_DECommentPatchView_h
#define DE_DECommentPatchView_h

#import <EditorLib/DECommentPatchViewLayout.h>
#import <Utils/DDefines.h>

#import "DEPatchView.h"

NS_ASSUME_NONNULL_BEGIN

@interface DECommentPatchView : DEPatchView

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)setSize:(CGSize)size;
- (void)addWidth:(CGFloat)width;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DECommentPatchView_h
