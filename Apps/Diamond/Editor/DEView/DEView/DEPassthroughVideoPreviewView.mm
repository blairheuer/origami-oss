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

#import "DEPassthroughVideoPreviewView.h"

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kHighlightBorderWidth = 3.0;
static const CGFloat kHighlightCornerRadius = 4.0;

@implementation DEPassthroughVideoPreviewView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.wantsLayer = YES;
  }
  return self;
}

- (BOOL)acceptsFirstResponder
{
  return YES;
}

- (nullable NSView *)hitTest:(NSPoint)point
{
  if (_allowInteraction) {
    return [super hitTest:point];
  }
  return nil;
}

- (void)setAllowInteraction:(BOOL)allowInteraction
{
  _allowInteraction = allowInteraction;
  if (_allowInteraction) {
    self.controlsStyle = AVPlayerViewControlsStyleInline;
  } else {
    self.controlsStyle = AVPlayerViewControlsStyleNone;
  }
}

- (void)setSelected:(BOOL)selected
{
  if (_selected != selected) {
    _selected = selected;
    [self _updateSelectedAppearance];
  }
}

- (void)_updateSelectedAppearance
{
  if (_selected) {
    self.layer.borderWidth = kHighlightBorderWidth;
    self.layer.borderColor = [NSColor keyboardFocusIndicatorColor].CGColor;
    self.layer.cornerRadius = kHighlightCornerRadius;
  } else {
    self.layer.borderWidth = 0;
    self.layer.borderColor = nil;
    self.layer.cornerRadius = 0;
  }
}

#pragma mark - First Responder Actions

- (void)copy:(id)sender
{
  [_videoPlayerActionDelegate videoPreviewViewPerformCopy:self];
}

@end

NS_ASSUME_NONNULL_END
