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

#import <EditorLib/DEPatchViewLayout.h>

@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/**
 * Choose the correct DEPatchViewLayout subclass to instantiate, given the model.
 */
@interface DEPatchViewLayout (Utils)

+ (Class)layoutForPatch:(DEPatchInstance *)patch;

/// Returns a receiver frame with rename space left of a destination, avoiding occupied frames.
- (CGRect)frameInGridToLeftOfPoint:(CGPoint)point avoidingFrames:(NSArray<NSValue *> *)frames;

@end

NS_ASSUME_NONNULL_END
