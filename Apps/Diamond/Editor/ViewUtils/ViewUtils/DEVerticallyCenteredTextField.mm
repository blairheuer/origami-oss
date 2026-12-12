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

#import "DEVerticallyCenteredTextField.h"

#import <Utils/DDefines.h>

@interface DEVerticallyCenteredTextFieldCell : NSTextFieldCell

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) CGFloat cornerRadius;

@end

@implementation DEVerticallyCenteredTextFieldCell

- (NSRect)adjustedFrameToVerticallyCenterText:(NSRect)frame
{
  const CGFloat minimumHeight = [self cellSizeForBounds:frame].height;

  NSRect titleFrame = [super titleRectForBounds:frame];
  titleFrame.origin.y += (titleFrame.size.height - minimumHeight) / 2;
  titleFrame.size.height = minimumHeight;

  return titleFrame;
}

- (void)editWithFrame:(NSRect)aRect
               inView:(NSView *)controlView
               editor:(NSText *)editor
             delegate:(id)delegate
                event:(NSEvent *)event
{
  [super editWithFrame:[self adjustedFrameToVerticallyCenterText:aRect]
                inView:controlView
                editor:editor
              delegate:delegate
                 event:event];
}

- (void)selectWithFrame:(NSRect)aRect
                 inView:(NSView *)controlView
                 editor:(NSText *)editor
               delegate:(id)delegate
                  start:(NSInteger)start
                 length:(NSInteger)length
{
  [super selectWithFrame:[self adjustedFrameToVerticallyCenterText:aRect]
                  inView:controlView
                  editor:editor
                delegate:delegate
                   start:start
                  length:length];
}

- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
  if (_cornerRadius == 0) {
    [super drawWithFrame:frame inView:view];
    return;
  }

  NSBezierPath *newBounds = [NSBezierPath bezierPathWithRoundedRect:frame xRadius:_cornerRadius yRadius:_cornerRadius];
  [newBounds addClip];
  [super drawWithFrame:frame inView:view];
  [newBounds setLineWidth:1];
  [self.backgroundColor setStroke];
  [newBounds stroke];
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)view
{
  [super drawInteriorWithFrame:[self adjustedFrameToVerticallyCenterText:frame] inView:view];
}

@end

@implementation DEVerticallyCenteredTextField

+ (Class)cellClass
{
  return DEVerticallyCenteredTextFieldCell.class;
}

- (void)setCornerRadius:(CGFloat)cornerRadius
{
  ((DEVerticallyCenteredTextFieldCell *)self.cell).cornerRadius = cornerRadius;
}

@end
