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

#import "DEComponentDetailPortRowView.h"

#import <DEView/DEView.h>
#import <OrigamiStyles/NSColor+DEColors.h>

static CGFloat const kCircleSize = 11;

@interface DYCircleView : DYView <DYAutoSizableView>
@end

@implementation DYCircleView

- (instancetype)init
{
  self = [super initWithFrame:NSMakeRect(0, 0, kCircleSize, kCircleSize)];
  if (!self) {
    return nil;
  }

  self.layer.cornerRadius = 5.5;
  self.layer.borderWidth = 1.5;
  self.layer.backgroundColor = [NSColor deComponentInfoRowCircleStroke].CGColor;
  self.layer.borderColor = [NSColor deComponentInfoRowCircleStroke].CGColor;

  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSizeMake(kCircleSize, kCircleSize);
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end

@implementation DEComponentDetailPortRowView {
  DYCircleView *_circleView;
}

- (NSView<DYAutoSizableView> *)leadingIconView
{
  if (!_circleView) {
    _circleView = [[DYCircleView alloc] init];
  }
  return _circleView;
}

- (CGFloat)leadingIconViewTrailingMargin
{
  return 8;
}

- (void)configureLeadingIcon:(BOOL)selected
{
  if (selected) {
    self.leadingIconView.layer.backgroundColor = [NSColor deComponentInfoRowCircleSelectedFill].CGColor;
    self.leadingIconView.layer.borderColor = [NSColor deComponentInfoRowCircleSelectedStroke].CGColor;
  } else {
    self.leadingIconView.layer.backgroundColor = [NSColor deComponentInfoRowCircleFill].CGColor;
    self.leadingIconView.layer.borderColor = [NSColor deComponentInfoRowCircleStroke].CGColor;
  }
}

@end
