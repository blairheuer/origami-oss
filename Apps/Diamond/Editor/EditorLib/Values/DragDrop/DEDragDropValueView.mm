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

#import "DEDragDropValueView.h"

#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

@interface DEDragDropValueView ()
@property (nonatomic, assign) BOOL isDropTarget;
@end

@implementation DEDragDropValueView {
  id<DEDragDropValueHandler> _dropHandler;
  __weak id<DEDragDropValueViewDelegate> _delegate;
}

- (instancetype)initWithFrame:(CGRect)frame
                     delegate:(id<DEDragDropValueViewDelegate>)delegate
                  dropHandler:(id<DEDragDropValueHandler>)dropHandler
{
  self = [super initWithFrame:frame];
  if (self) {
    _delegate = delegate;
    _dropHandler = dropHandler;
    // Configure our handler
    [_dropHandler configureDropForView:self];
  }
  return self;
}

- (void)setIsDropTarget:(BOOL)isDropTarget
{
  DSetterReturnIfSameValue(_isDropTarget, isDropTarget);
  _isDropTarget = isDropTarget;
  [self setNeedsDisplay:YES];
}

- (NSDragOperation)_validateDrag:(id<NSDraggingInfo>)sender
{
  if ([_dropHandler validatePotentialDragDrop:sender forView:self]) {
    self.isDropTarget = YES;
    // We only support dropping to set values here so return the link icon
    return NSDragOperationLink;
  }
  self.isDropTarget = NO;
  return NSDragOperationNone;
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
  return [self _validateDrag:sender];
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender
{
  return [self _validateDrag:sender];
}

- (void)draggingExited:(id<NSDraggingInfo>)sender
{
  self.isDropTarget = NO;
}

- (void)draggingEnded:(id<NSDraggingInfo>)sender
{
  self.isDropTarget = NO;
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
  DEValue *const value = [_dropHandler getValueFromDrop:sender onView:self];
  if (!value) {
    return NO;
  }
  // Notify of our new value
  [_delegate dragDropView:self didDropValue:value];
  return YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
  // Highlight as blue when a drop target, and hide subviews to show a solid color
  if (self.isDropTarget) {
    self.backgroundColor = NSColor.fbeAccentColor;
    self.layer.cornerRadius = DEStyle.patchCornerRadius;
    [self.subviews enumerateObjectsUsingBlock:^(__kindof NSView *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      obj.hidden = YES;
    }];
  } else {
    self.backgroundColor = NSColor.clearColor;
    self.layer.cornerRadius = 0;
    [self.subviews enumerateObjectsUsingBlock:^(__kindof NSView *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      obj.hidden = NO;
    }];
  }
}

@end
