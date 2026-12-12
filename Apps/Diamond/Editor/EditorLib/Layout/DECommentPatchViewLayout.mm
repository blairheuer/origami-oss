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

#import "DECommentPatchViewLayout.h"

#import <cmath>

#import <EditorLib/DEGraphComponentLayoutQueries.h>
#import <EditorLib/DEStyle.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>

NS_ASSUME_NONNULL_BEGIN

const CGSize kDECommentMinSize = {10, 6};
static const CGFloat kDEPatchComponentTitleHeight = deGrid * 3;

@implementation DECommentPatchViewLayout

- (instancetype)layoutWithSize:(CGSize)size
{
  if (CGSizeEqualToSize(size, self.size)) {
    return self;
  }

  DECommentPatchViewLayout *result = [[[self class] alloc] initWithPatch:self.patch
                                                                  origin:self.frame.origin
                                                                    size:size
                                                                   title:nil
                                                                subtitle:nil
                                                                typeName:nil
                                                           prototypeName:self.prototypeName
                                                          layoutDelegate:self.layoutDelegate];

  return result;
}

+ (CGSize)roundCommentSize:(CGSize)sizeVal
{
  /* Restrict size value to:
   * - be integral
   * - be greater than the min size
   */
  return NSMakeSize(std::max(std::round(sizeVal.width), kDECommentMinSize.width),
                    std::max(std::round(sizeVal.height), kDECommentMinSize.height));
}

- (BOOL)includeDebugText
{
  return NO;
}

- (CGSize)incrementForResizingComment
{
  // This is a backwards-compatibility thing: comment height is in 1x deGrid instead of 2x
  return {DEGraphGrid.width, DEGraphGrid.height / 2};
}

- (CGSize)commentMinFrameSize
{
  const CGSize roundCommentSize = [DECommentPatchViewLayout roundCommentSize:self.size];
  const CGSize gridSize = [self incrementForResizingComment];
  return CGSizeMake(roundCommentSize.width * gridSize.width, roundCommentSize.height * gridSize.height);
}

- (CGSize)commentTopBackgroundSize
{
  const CGSize minFrameSize = [self commentMinFrameSize];
  const CGFloat defaultTitleHeight = kDEPatchComponentTitleHeight - [DEStyle patchBorderPadding];
  // Dynamically resize to fit the contents of multi-line comments
  const NSRect commentRect =
    [self.titleAttributed boundingRectWithSize:CGSizeMake(minFrameSize.width - 2 * [DEStyle patchCommentPadding], 1000)
                                       options:NSStringDrawingUsesLineFragmentOrigin];
  // This magical adjustment should be looked into more closely, but the field clips
  // on multi-line comments (try two or three to confirm) without it.
  const CGFloat magicalAdjustmentToAvoidClipping = 5.;
  CGFloat commentHeightWithPadding =
    commentRect.size.height + 2 * [DEStyle patchCommentPadding] + magicalAdjustmentToAvoidClipping;

  return CGSizeMake(minFrameSize.width, MAX(defaultTitleHeight, commentHeightWithPadding));
}

- (CGRect)commentTextFieldFrame
{
  const CGSize topBackgroundSize = [self commentTopBackgroundSize];
  return CGRectInset({CGPointZero, topBackgroundSize}, [DEStyle patchCommentPadding], [DEStyle patchCommentPadding]);
}

- (BOOL)rectIntersectsTopBackground:(CGRect)rect
{
  CGSize topBackgroundSize = [self commentTopBackgroundSize];
  CGRect topBackgroundInGrid =
    CGRectMake(self.frame.origin.x, self.frame.origin.y, topBackgroundSize.width, topBackgroundSize.height);
  return CGRectIntersectsRect(rect, topBackgroundInGrid);
}

- (void)measureBoundaries
{
  const CGSize minFrameSize = [self commentMinFrameSize];
  const CGSize topBackgroundSize = [self commentTopBackgroundSize];
  const CGFloat frameHeight = MAX(topBackgroundSize.height + [DEStyle patchCornerRadius], minFrameSize.height);
  self.frame = {self.frame.origin, CGSizeMake(minFrameSize.width, frameHeight)};
}

@end

NS_ASSUME_NONNULL_END
