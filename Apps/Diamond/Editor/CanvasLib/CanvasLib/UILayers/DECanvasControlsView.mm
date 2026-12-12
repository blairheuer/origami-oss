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

#import "DECanvasControlsView.h"

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSNumberFormatter+DEAdditions.h>
#import <pop/POP.h>

static const CGFloat kZoomTextInset = 10.;
static NSString *const POPFadeOutKey = @"fadeOut";
static const NSTimeInterval fadeOutDelay = 0.2;

@implementation DECanvasControlsView {
  DYContainer *_root;
  DYView *_zoomWrapperView;
  DYContainer *_zoomWrapper;
  DYLabel *_zoomLabel;
  DYNode *_zoomLabelNode;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    _zoomLevel = 1.; // Reasonable default to avoid division by zero.
    self.userInteractionEnabled = NO;

    DYView *const containerView = [DYView new];
    containerView.userInteractionEnabled = NO;
    _root = [DYContainer newWithView:containerView];
    _root.origin = [DYPosition Zero];
    _root.size = [DYSize fromCGSize:frameRect.size];
    [self addSubview:containerView];

    _zoomWrapperView = [DYView new];
    _zoomWrapperView.wantsLayer = YES;
    _zoomWrapperView.layer.cornerRadius = [DEStyle canvasOverlayCornerRadius];
    _zoomWrapperView.backgroundColor = [NSColor fbeCanvasOverlayBackgroundColor];
    _zoomWrapperView.alphaValue = 0.; // Starts faded out
    _zoomWrapper = [DYContainer newWithView:_zoomWrapperView];
    _zoomWrapper.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    _zoomWrapper.origin = [DYPosition X:kZoomTextInset Y:-kZoomTextInset alignment:DYAlignmentBottomLeft];
    _zoomWrapper.paddings = [DYEdgeInsets T:2 R:7 B:2 L:7];
    [_root addChild:_zoomWrapper];

    _zoomLabel = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""
                                                                                           attributes:@{}]];
    _zoomLabelNode = [DYNode newWithView:_zoomLabel];
    _zoomLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [_zoomWrapper addChild:_zoomLabelNode];
  }
  return self;
}

- (void)setZoomLevel:(CGFloat)zoomLevel
{
  DSetterReturnIfSameValue(_zoomLevel, zoomLevel);

  // Note when first set, so that we will not show the zoom overlay at start.
  const BOOL zoomLevelChangedFromInitial = _zoomLevel != 0;

  _zoomLevel = zoomLevel;

  if (!zoomLevelChangedFromInitial) {
    return;
  }

  [_zoomLabel setAttributedString:[[NSAttributedString alloc]
                                    initWithString:[NSNumberFormatter.percentFormatter stringFromNumber:@(_zoomLevel)]
                                        attributes:@{
                                          NSForegroundColorAttributeName : [NSColor fbeCanvasOverlayTextColor],
                                          NSFontAttributeName : [NSFont fbeCanvasOverlayValueFont],
                                        }]];
  [_zoomLabelNode setNeedsLayout]; // Adjust to potentially resized text

  // Remove any existing animation.
  if (POPSpringAnimation *const existing = [_zoomWrapperView pop_animationForKey:POPFadeOutKey]) {
    [_zoomWrapperView pop_removeAnimationForKey:POPFadeOutKey];
  }
  _zoomWrapperView.alphaValue = 1.0;

  // If not live zooming, then set to fade out.
  POPSpringAnimation *const anim = [POPSpringAnimation animationWithPropertyNamed:kPOPViewAlphaValue];
  anim.beginTime = CACurrentMediaTime() + fadeOutDelay;
  anim.toValue = @0.0;
  [_zoomWrapperView pop_addAnimation:anim forKey:POPFadeOutKey];
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
}

@end
