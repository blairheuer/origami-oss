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

#import "DETokenFieldCell.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEFormBorderedTextFieldCellHelper.h>

@implementation DETokenFieldCell

- (NSRect)drawingRectForBounds:(NSRect)rect
{
  return [super drawingRectForBounds:[DEFormBorderedTextFieldCellHelper rectForRect:rect
                                                                           withFont:self.font
                                                                    verticalPadding:-1]];
}

- (NSRect)titleRectForBounds:(NSRect)rect
{
  rect = [super titleRectForBounds:rect];
  return [DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font verticalPadding:-1];
}

- (void)editWithFrame:(NSRect)rect
               inView:(NSView *)controlView
               editor:(NSText *)textObj
             delegate:(id)delegate
                event:(NSEvent *)event
{
  [super editWithFrame:[DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font verticalPadding:-1]
                inView:controlView
                editor:textObj
              delegate:delegate
                 event:event];
}

- (void)selectWithFrame:(NSRect)rect
                 inView:(NSView *)controlView
                 editor:(NSText *)textObj
               delegate:(id)delegate
                  start:(NSInteger)selStart
                 length:(NSInteger)selLength
{
  // There is a weird crash when you tab in here that this gets called without a textObj which ends
  // up calling some private method further down with a nil window and throwing an exception. Just
  // ignore this call if the textObj is nil to avoid this.
  if (textObj == nil) {
    return;
  }
  [super selectWithFrame:[DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font verticalPadding:-1]
                  inView:controlView
                  editor:textObj
                delegate:delegate
                   start:selStart
                  length:selLength];
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  [super drawWithFrame:[DEFormBorderedTextFieldCellHelper rectForRect:cellFrame withFont:self.font verticalPadding:-1]
                inView:controlView];

  controlView.wantsLayer = YES;
  controlView.layer.cornerRadius = 4;
  controlView.layer.backgroundColor = [NSColor deTextFieldBackground].CGColor;
}

- (NSRect)expansionFrameWithFrame:(NSRect)cellFrame inView:(NSView *)view
{
  [DEFormBorderedTextFieldCellHelper drawCustomHairlineInView:view];
  return [super expansionFrameWithFrame:cellFrame inView:view];
}

@end
