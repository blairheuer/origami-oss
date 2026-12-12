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

#import "DEViewerDragInformationView.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <pop/POP.h>

@implementation DEViewerDragInformationView {
  DEView *_containerView;
  NSTextField *_infoLabel;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.userInteractionEnabled = NO;

  _containerView = [[DEView alloc] initWithFrame:self.bounds];
  _containerView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _containerView.backgroundColor = [[NSColor fbeAccentColor] colorWithAlphaComponent:0.7];
  _containerView.alphaValue = 0;
  [self addSubview:_containerView];

  _infoLabel = [[NSTextField alloc] initWithFrame:CGRectInset(_containerView.bounds, 10, 10)];
  _infoLabel.wantsLayer = YES;
  _infoLabel.selectable = NO;
  _infoLabel.bordered = NO;
  _infoLabel.editable = NO;
  _infoLabel.drawsBackground = NO;
  _infoLabel.lineBreakMode = NSLineBreakByWordWrapping;
  _infoLabel.alignment = NSTextAlignmentCenter;
  _infoLabel.textColor = [NSColor whiteColor];
  _infoLabel.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [_containerView addSubview:_infoLabel];

  [self updateContextLabel];

  return self;
}

- (void)setVisible:(BOOL)visible
{
  DSetterReturnIfSameValue(_visible, visible);

  _visible = visible;

  [self animateOpacityTo:visible ? 1.f : 0.f];
}

- (void)setContext:(DEViewerDragInformationContext)context
{
  DSetterReturnIfSameValue(_context, context);

  _context = context;

  [self updateContextLabel];
}

- (void)updateContextLabel
{
  if (_context == DEViewerDragInformationContextDocking) {
    _infoLabel.stringValue = NSLocalizedString(@"Release to dock in editor.", nil);
  } else {
    _infoLabel.stringValue = NSLocalizedString(@"Release to undock from editor.", nil);
  }
  [self setNeedsLayout];
}

- (void)layout
{
  [super layout];
  CGSize optimalSize = [_infoLabel sizeThatFits:CGRectInset(self.bounds, 10, 10).size];
  CGFloat centerX = CGRectGetMidX(self.bounds) - (optimalSize.width / 2);
  _infoLabel.frame =
    CGRectMake(centerX, CGRectGetMaxY(self.bounds) - (optimalSize.height + 10), optimalSize.width, optimalSize.height);
}

- (void)animateOpacityTo:(CGFloat)opacity
{
  POPBasicAnimation *animation = [_containerView pop_animationForKey:@"toggleCursorVisibility"];
  if (animation) {
    animation.toValue = @(opacity);
  } else {
    animation = [POPBasicAnimation animationWithPropertyNamed:@"alpha"];
    animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    animation.duration = 0.15;
    animation.fromValue = @(_containerView.alphaValue);
    animation.toValue = @(opacity);
    animation.property = [POPAnimatableProperty propertyWithName:kPOPViewAlphaValue];
    [_containerView pop_addAnimation:animation forKey:@"toggleCursorVisibility"];
  }
}

@end
