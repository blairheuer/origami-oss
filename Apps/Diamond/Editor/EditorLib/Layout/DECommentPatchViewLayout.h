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
#import <EditorLib/DEPortValuesManager.h>
#import <Utils/DDefines.h>

typedef NS_ENUM(NSInteger, DECommentResizeSource) {
  DENone,
  DETopLeftCorner,
  DETopEdge,
  DETopRightCorner,
  DELeftEdge,
  DEBottomLeftCorner,
  DEBottomEdge,
  DEBottomRightCorner,
  DERightEdge,
};

NS_ASSUME_NONNULL_BEGIN

extern const CGSize kDECommentMinSize;

@interface DECommentPatchViewLayout : DEPatchViewLayout

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)layoutWithSize:(CGSize)size;

// Comment Functions
+ (CGSize)roundCommentSize:(CGSize)sizeVal;
- (CGSize)commentTopBackgroundSize;
- (CGRect)commentTextFieldFrame;
- (BOOL)rectIntersectsTopBackground:(CGRect)rect;

@end

NS_ASSUME_NONNULL_END
