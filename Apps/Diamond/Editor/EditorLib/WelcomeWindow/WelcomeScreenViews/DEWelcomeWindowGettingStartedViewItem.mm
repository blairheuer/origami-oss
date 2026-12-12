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

#import "DEWelcomeWindowGettingStartedViewItem.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEWelcomeWindowSidebarItem.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DEWelcomeWindowGettingStartedView

D_FINAL_CLASS
@interface DEWelcomeWindowGettingStartedView : DYContainerView
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, strong) DEWelcomeWindowSidebarItem *item;
@property (nonatomic, assign) BOOL current;

@end

@implementation DEWelcomeWindowGettingStartedView {
  DYImageView *_iconImageView;
  DYLabel *_titleLabel;
  DYView *_highlightBackground;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  [self _configureView];

  return self;
}

static NSDictionary<NSAttributedStringKey, id> *_titleAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    attrs = @ {
      NSFontAttributeName : NSFont.fbeWelcomeWindowRecentTitleFont,
      NSForegroundColorAttributeName : NSColor.deUIBlack85,
      NSParagraphStyleAttributeName : paragraphStyle,
    };
  });
  return attrs;
}

- (void)_configureView
{
  self.root.alignment = DYAlignmentLeft;
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.paddings = [DYEdgeInsets Horizontal:12];

  _highlightBackground = [DYView new];
  const auto highlightContainer = [DYContainer newWithView:_highlightBackground];
  highlightContainer.alignment = DYAlignmentLeft;
  highlightContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:28]];
  highlightContainer.direction = DYContainerDirectionHorizontal;

  _highlightBackground.layer.cornerRadius = 8;
  _highlightBackground.backgroundColor = [NSColor clearColor];
  [self.root addChild:highlightContainer];

  _iconImageView = [DYImageView new];
  const auto imageNode = [DYNode newWithView:_iconImageView];
  imageNode.size = [DYSize Same:[DYDimension Fixed:16]];
  imageNode.margins = [DYEdgeInsets T:0 R:6 B:0 L:10];

  [highlightContainer addChild:imageNode];

  _titleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  const auto titleNode = [DYNode newWithView:_titleLabel];
  titleNode.size = [DYSize Same:DYDimension.Auto];
  [highlightContainer addChild:titleNode];
}

- (void)setCurrent:(BOOL)current
{
  _current = current;
  if (_current) {
    _highlightBackground.backgroundColor = [NSColor deGettingStartedSelection];
  } else {
    _highlightBackground.backgroundColor = [NSColor clearColor];
  }
}

- (void)setItem:(DEWelcomeWindowSidebarItem *)item
{
  _item = item;

  [_item matchTemplate:NULL
                  file:NULL
                   tab:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSInteger index, BOOL current) {
                     self->_iconImageView.image = icon;
                     [self->_titleLabel setAttributedString:[[NSAttributedString alloc] initWithString:title
                                                                                            attributes:_titleAttrs()]];
                     [self setCurrent:current];
                   }];
}

@end

#pragma mark - DEWelcomeWindowGettingStartedViewItem

@implementation DEWelcomeWindowGettingStartedViewItem {
  DEWelcomeWindowGettingStartedView *_cellView;
}

- (void)loadView
{
  _cellView = [DEWelcomeWindowGettingStartedView new];
  _cellView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  self.view = _cellView;
}

- (void)prepareForReuse
{
  [super prepareForReuse];
  _cellView.current = _cellView.current;
}

- (void)setItem:(DEWelcomeWindowSidebarItem *)item
{
  _item = item;
  _cellView.item = item;
}

@end

NS_ASSUME_NONNULL_END
