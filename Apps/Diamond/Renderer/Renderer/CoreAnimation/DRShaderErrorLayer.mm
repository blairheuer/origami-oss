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

#import "DRShaderErrorLayer.h"

#import <Foundation/Foundation.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DESafeAccess.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#include <algorithm>

@implementation DRShaderErrorLayer {
  CATextLayer *_title;
  CATextLayer *_subtitle;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.delegate = DESafeCastToProtocol(self.class, CALayerDelegate);
  self.backgroundColor = [DRColor redColor].CGColor;

  _title = [CATextLayer layer];
  _title.delegate = DESafeCastToProtocol(self.class, CALayerDelegate);
  _title.foregroundColor = [DRColor whiteColor].CGColor;
  _title.alignmentMode = kCAAlignmentCenter;
  _title.wrapped = YES;
  _title.string = NSLocalizedString(@"Unexpected shader rendering error", @"");
  [self addSublayer:_title];

  _subtitle = [CATextLayer layer];
  _subtitle.delegate = DESafeCastToProtocol(self.class, CALayerDelegate);
  _subtitle.foregroundColor = [[DRColor whiteColor] colorWithAlphaComponent:0.7].CGColor;
  _subtitle.alignmentMode = kCAAlignmentCenter;
  _subtitle.wrapped = YES;
  _subtitle.string = NSLocalizedString(@"Please report this to the Origami team.", @"");
  [self addSublayer:_subtitle];

  return self;
}

- (void)setContentsScale:(CGFloat)contentsScale
{
  [super setContentsScale:contentsScale];

  _title.contentsScale = contentsScale;
  _subtitle.contentsScale = contentsScale;
}

// Prevent implicit animations on our sublayers.
+ (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event
{
  return (id)[NSNull null];
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  const CGFloat verticalSpacing = 4;
  const CGFloat textPadding = 16.0;
  const CGFloat minTextWidth = 56.0;
  const BOOL smallWidth = self.bounds.size.width < 120;

  CGSize textBoundingSize =
    CGSizeMake(std::max(minTextWidth, self.bounds.size.width - textPadding * 2), self.bounds.size.height);

  CGFloat titleFontSize = smallWidth ? 12 : 14;
  DRFont *titleFont = [DRFont systemFontOfSize:titleFontSize];
  _title.font = (__bridge CFTypeRef)titleFont;
  _title.fontSize = titleFontSize;
  CGRect titleRect = [_title.string boundingRectWithSize:textBoundingSize
                                                 options:NSStringDrawingUsesLineFragmentOrigin
                                              attributes:@{NSFontAttributeName : titleFont}
                                                 context:nil];

  CGFloat subtitleFontSize = 12;
  DRFont *subtitleFont = [DRFont systemFontOfSize:subtitleFontSize];
  _subtitle.font = (__bridge CFTypeRef)subtitleFont;
  _subtitle.fontSize = subtitleFontSize;
  CGRect subtitleRect = [_subtitle.string boundingRectWithSize:textBoundingSize
                                                       options:NSStringDrawingUsesLineFragmentOrigin
                                                    attributes:@{NSFontAttributeName : subtitleFont}
                                                       context:nil];

  // Vertically center the title+subtitle stack; if the subtitle doesn't fit,
  // center the title alone and hide the subtitle.
  const CGFloat stackHeight = titleRect.size.height + verticalSpacing + subtitleRect.size.height;
  const BOOL showSubtitle = stackHeight + 2 * verticalSpacing <= self.bounds.size.height;
  CGFloat y =
    showSubtitle ? (self.bounds.size.height - stackHeight) / 2 : (self.bounds.size.height - titleRect.size.height) / 2;

  _title.frame = {
    .origin = {(self.bounds.size.width - titleRect.size.width) / 2, y},
    .size = titleRect.size,
  };
  y += titleRect.size.height + verticalSpacing;

  if (showSubtitle) {
    _subtitle.opacity = 1.0;
    _subtitle.frame = {
      .origin = {(self.bounds.size.width - subtitleRect.size.width) / 2, y},
      .size = subtitleRect.size,
    };
  } else {
    _subtitle.opacity = 0.0;
  }
}

@end
