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

#import "DEImageButton.h"

#import <ViewUtils/DEControlStateUtils.h>

using namespace diamond;

@implementation DEImageButton {
  NSImageView *_imageView;
  state_image_map _images;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _imageView = [[NSImageView alloc] initWithFrame:CGRectZero];
  _imageView.enabled = YES;
  [self addSubview:_imageView];
  return self;
}

- (void)setContentTintColor:(NSColor *)contentTintColor
{
  _contentTintColor = [contentTintColor copy];
  _imageView.contentTintColor = contentTintColor;
}

- (void)setImage:(NSImage *)image forState:(DEControlState)state
{
  if (setImageForState(_images, image, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSImage *)imageForState:(DEControlState)state
{
  return imageForState(_images, state);
}

#pragma mark Layout & Display

- (CGSize)sizeThatFits:(CGSize)size
{
  return imageForState(_images, DEControlStateNormal).size;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return imageForState(_images, DEControlStateNormal).size;
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (void)layout
{
  [super layout];
  _imageView.frame = self.bounds;
}

- (void)updateLayer
{
  [super updateLayer];
  _imageView.image = [self imageForState:self.state];
}

#pragma mark - Focus Ring

- (NSRect)focusRingMaskBounds
{
  return _imageView.frame;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithOvalInRect:_imageView.frame] fill];
}

@end
