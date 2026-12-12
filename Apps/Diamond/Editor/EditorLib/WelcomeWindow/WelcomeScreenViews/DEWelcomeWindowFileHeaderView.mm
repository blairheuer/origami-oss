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

#import "DEWelcomeWindowFileHeaderView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

@implementation DEWelcomeWindowFileHeaderView {
  NSString *_title;
  DYLabel *_titleLabel;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    self.root.size = [DYSize fromCGSize:frameRect.size];
    [self _setupViews];
  }
  return self;
}

- (void)_setupViews
{
  self.root.alignment = DYAlignmentTopLeft;
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.paddings = [DYEdgeInsets T:0 R:8 B:7 L:20];
  self.root.horizontalSpacing = [DYSpacing Between];

  _title = @"";
  _titleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *titleNode = [DYNode newWithView:_titleLabel];
  titleNode.size = [DYSize Same:DYDimension.Auto];

  [self.root addChild:titleNode];
}

- (void)setTitle:(NSString *)title
{
  if (!title) {
    return;
  }
  _title = [title copy];
  [_titleLabel setAttributedString:[[NSAttributedString alloc]
                                     initWithString:_title
                                         attributes:@{
                                           NSFontAttributeName : NSFont.fbeWelcomeWindowSidebarSectionHeadingFont,
                                           NSForegroundColorAttributeName : NSColor.deUIBlack30
                                         }]];

  [self.root setNeedsLayout];
}

- (NSString *)title
{
  return _title;
}

@end
