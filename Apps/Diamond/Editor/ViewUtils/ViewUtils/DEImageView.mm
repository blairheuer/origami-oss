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

#import "DEImageView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>

#import "DEInspectorMediaUtils.h"

NS_ASSUME_NONNULL_BEGIN

using namespace diamond::inspector;

@interface DEImageView ()
@property (nonatomic, assign) BOOL isDragTarget;
@end

@implementation DEImageView {
  NSColor *_currentColor;
}

@dynamic backgroundColor;

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  _userInteractionEnabled = YES;
  return self;
}

- (nullable NSView *)hitTest:(NSPoint)aPoint
{
  return self.userInteractionEnabled ? [super hitTest:aPoint] : nil;
}

- (void)setIsDragTarget:(BOOL)isDragTarget
{
  DSetterReturnIfSameValue(_isDragTarget, isDragTarget);

  _isDragTarget = isDragTarget;

  [self setNeedsDisplay:YES];
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
  self.isDragTarget = YES;
  return NSDragOperationCopy;
}

- (void)draggingExited:(nullable id<NSDraggingInfo>)sender
{
  self.isDragTarget = NO;
}

- (void)draggingEnded:(id<NSDraggingInfo>)sender
{
  self.isDragTarget = NO;
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
  if (!_delegate) {
    return NO;
  }
  NSArray<NSString *> *fileTypes = [_delegate allowedFileExtensionsForImageView:self];
  return handleDrag(sender, fileTypes, ^BOOL(NSURL *fileURL) {
    [self->_delegate imageView:self updatedResourceWithURL:fileURL sourceResourceInfo:nil];
    // Still return NO here because we don't want NSImageView to change our image for us
    // we want it to go through our resource pipeline and ensure it's valid before reflecting
    // the change.
    return NO;
  });
}

- (void)keyDown:(NSEvent *)theEvent
{
  [self interpretKeyEvents:@[ theEvent ]];
}

- (void)deleteBackward:(nullable id)sender
{
  [self.delegate imageViewDidDeleteResource:self];
}

- (void)deleteForward:(nullable id)sender
{
  [self.delegate imageViewDidDeleteResource:self];
}

- (void)paste:(id)sender
{
  if (!_canAcceptImageData) {
    return;
  }
  NSArray *contentTypes = [self.delegate allowedPastedDataContentTypesForImageView:self];
  NSArray *fileTypes = [self.delegate allowedFileExtensionsForImageView:self];
  handlePaste(
    contentTypes,
    fileTypes,
    ^(NSURL *fileURL, DEResourceInfo *_Nullable sourceResourceInfo) {
      [self.delegate imageView:self updatedResourceWithURL:fileURL sourceResourceInfo:sourceResourceInfo];
    },
    ^(NSData *pasteboardData, NSString *type, DEResourceInfo *_Nullable sourceResourceInfo) {
      [self.delegate imageView:self
        updatedResourceWithData:pasteboardData
                         ofType:type
             sourceResourceInfo:sourceResourceInfo];
    });
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  // If we are the first responder or a drag/drop target we should draw our focus ring
  if ((_showFocusRingWhenDropTarget && _isDragTarget) || self.window.firstResponder == self) {
    [NSGraphicsContext saveGraphicsState];
    NSSetFocusRingStyle(NSFocusRingOnly);
    [[NSBezierPath bezierPathWithRect:CGRectInset(self.bounds, 2, 2)] fill];
    [NSGraphicsContext restoreGraphicsState];
  }
}

@end

NS_ASSUME_NONNULL_END
