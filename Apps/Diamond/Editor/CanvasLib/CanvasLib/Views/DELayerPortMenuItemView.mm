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

#import "DELayerPortMenuItemView.h"

#import <Inspector/DEInspectorPublishPortButton.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>

@implementation DELayerPortMenuItemView {
  NSTextField *_label;
  DEInspectorPublishPortButton *_publishButton;

  BOOL _alreadyBound;
  NSTrackingArea *_trackingArea;
}

+ (CGRect)frameForTitle:(NSString *)title
{
  CGSize size = [title sizeWithAttributes:@{NSFontAttributeName : [NSFont labelFontOfSize:NSFont.labelFontSize]}];
  return CGRectMake(0, 0, size.width + 60, 20);
}

- (instancetype)initWithFrame:(CGRect)frame
                         port:(DEPortModel *)port
                    component:(NSUInteger)component
                        title:(NSString *)title
                 bindingModel:(nullable DEPortBindingModel *)bindingModel
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  self->_port = [port copy];
  self->_component = component;
  self->_title = [title copy];
  self->_alreadyBound = [bindingModel isBoundToEntirePort] || [bindingModel componentBound:component];

  // Create the publish button and the label for the UI
  _label = [NSTextField labelWithString:_title];
  if (_alreadyBound) {
    _label.textColor = [NSColor fbeAccentColor];
  }
  [self addSubview:_label];

  _publishButton = [[DEInspectorPublishPortButton alloc] initWithFrame:CGRectZero];
  [self addSubview:_publishButton];

  // Add a click event
  NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clicked:)];
  [self addGestureRecognizer:click];

  return self;
}

- (void)updateTrackingAreas
{
  [super updateTrackingAreas];

  if (_trackingArea != nil) {
    [self removeTrackingArea:_trackingArea];
    _trackingArea = nil;
  }

  _trackingArea = [[NSTrackingArea alloc] initWithRect:self.bounds
                                               options:NSTrackingActiveInActiveApp | NSTrackingMouseEnteredAndExited
                                                 owner:self
                                              userInfo:nil];
  [self addTrackingArea:_trackingArea];

  // Since we invalidated the tracking area, we need to update the mouseover state too.
  NSPoint mousePoint = [self.window mouseLocationOutsideOfEventStream];
  NSPoint localPoint = [self convertPoint:mousePoint fromView:nil];
  _publishButton.selected = [self mouse:localPoint inRect:self.bounds];

  [self setNeedsLayout:YES];
  [self setNeedsDisplay:YES];

  // NSMenu has a bug where custom views can be duplicated if they're updated.
  // To fix this, we force the NSMenu to redraw and relayout.
  [self.window.contentView setNeedsLayout:YES];
  [self.window.contentView setNeedsDisplay:YES];
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  _publishButton.selected = YES;

  [self setNeedsLayout:YES];
  [self setNeedsDisplay:YES];
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  _publishButton.selected = NO;

  [self setNeedsLayout:YES];
  [self setNeedsDisplay:YES];
}

- (void)clicked:(id)sender
{
  NSMenuItem *menuItem = self.enclosingMenuItem;
  [menuItem.menu performActionForItemAtIndex:[menuItem.menu.itemArray indexOfObject:menuItem]];
  [menuItem.menu cancelTracking];
}

- (void)layout
{
  [super layout];

  const CGFloat padding = 4.f;
  CGSize publishButtonSize = [_publishButton sizeThatFits:CGSizeZero];
  _publishButton.frame = {{padding, (self.bounds.size.height - publishButtonSize.height) / 2}, publishButtonSize};

  CGFloat origin = CGRectGetMaxX(_publishButton.frame) + padding;
  CGFloat remainingSpace = self.bounds.size.width - (origin + padding);
  CGSize labelSize = [_label sizeThatFits:{remainingSpace, self.bounds.size.height}];
  _label.frame = {{origin, (self.bounds.size.height - _label.bounds.size.height) / 2}, labelSize};
}

@end
