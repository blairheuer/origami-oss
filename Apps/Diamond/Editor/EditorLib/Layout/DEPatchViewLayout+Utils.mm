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

#import "DEPatchViewLayout+Utils.h"

#import <Foundation/Foundation.h>

#import <EditorLib/DECommentPatchViewLayout.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEMediaPatchViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <Model/DEPatchModel+Classifications.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchViewLayout (Utils)

+ (Class)layoutForPatch:(DEPatchInstance *)patch
{
  if ([patch isComment]) {
    return [DECommentPatchViewLayout class];
  } else if ([patch isMediaPatch]) {
    return [DEMediaPatchViewLayout class];
  } else {
    return [DEDefaultPatchViewLayout class];
  }
}

- (CGRect)frameInGridToLeftOfPoint:(CGPoint)point avoidingFrames:(NSArray<NSValue *> *)frames
{
  const CGFloat spacing = [DEStyle patchEditorXGridOffset] + 5;
  const CGSize size = CGSizeMake(CGRectGetWidth(self.frame) / deGrid, CGRectGetHeight(self.frame) / deGrid);
  CGRect frame = CGRectMake(point.x - size.width - spacing, point.y, size.width, size.height);
  BOOL moved = NO;
  do {
    moved = NO;
    for (NSValue *occupied in frames) {
      if (CGRectIntersectsRect(CGRectInset(frame, -1, -1), occupied.rectValue)) {
        frame.origin.x = CGRectGetMinX(occupied.rectValue) - size.width - spacing;
        moved = YES;
      }
    }
  } while (moved);
  return frame;
}

@end

NS_ASSUME_NONNULL_END
