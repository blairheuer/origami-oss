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

#import "DEWelcomeWindowFileItemView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEWelcomeWindowSidebarItem.h"

#pragma mark - DEWelcomeWindowFileView

D_FINAL_CLASS
@interface DEWelcomeWindowFileView : DYContainerView
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, strong) DEWelcomeWindowSidebarItem *item;

@end

@implementation DEWelcomeWindowFileView {
  DYImageView *_iconImageView;
  DYLabel *_titleLabel;
  DYLabel *_subtitleLabel;
  DYNode *_titleNode;
  DYNode *_subtitleNode;
  DYNode *_imageNode;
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

static NSDictionary<NSAttributedStringKey, id> *_subtitleAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    attrs = @ {
      NSFontAttributeName : NSFont.fbeWelcomeWindowRecentSubtitleFont,
      NSForegroundColorAttributeName : NSColor.deUIBlack30,
      NSParagraphStyleAttributeName : paragraphStyle,
    };
  });
  return attrs;
}

- (void)_configureView
{
  self.root.alignment = DYAlignmentTopLeft;
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.paddings = [DYEdgeInsets T:5.5 R:12 B:0 L:12];

  _iconImageView = [DYImageView new];
  _imageNode = [DYNode newWithView:_iconImageView];
  _imageNode.size = [DYSize Same:[DYDimension Fixed:16]];
  _imageNode.margins = [DYEdgeInsets T:1.5 R:6. B:0 L:10.];

  [self.root addChild:_imageNode];

  const auto textRow = [DYContainer newWithView:[DYView new]];
  textRow.alignment = DYAlignmentTopLeft;
  textRow.direction = DYContainerDirectionVertical;
  textRow.size = [DYSize Same:DYDimension.Grow];

  [self.root addChild:textRow];

  _titleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];

  _titleNode = [DYNode newWithView:_titleLabel];
  _titleNode.size = [DYSize Same:DYDimension.Auto];
  [textRow addChild:_titleNode];

  _subtitleLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];

  _subtitleNode = [DYNode newWithView:_subtitleLabel];
  _subtitleLabel.useSingleLineMode = YES;
  _subtitleNode.size = [DYSize Same:DYDimension.Auto];
  [textRow addChild:_subtitleNode];
}

- (void)_updateUIForTemplates:(NSImage *)icon title:(NSString *)title andSubtitle:(NSString *)subtitle
{
  _imageNode.enable = YES;
  _iconImageView.image = icon;
  [_iconImageView.image setTemplate:YES];
  _titleNode.margins = [DYEdgeInsets Left:0];
  _subtitleNode.margins = [DYEdgeInsets T:0 R:0 B:2 L:0];
  [_titleLabel setAttributedString:[[NSAttributedString alloc] initWithString:title attributes:_titleAttrs()]];

  [_subtitleLabel setAttributedString:[[NSAttributedString alloc] initWithString:subtitle attributes:_subtitleAttrs()]];

  self.toolTip = nil;
}

- (void)_updateUIForFiles:(NSString *)title andSubtitle:(NSString *)subtitle
{
  _imageNode.enable = NO;
  _titleNode.margins = [DYEdgeInsets Left:10];
  _subtitleNode.margins = [DYEdgeInsets T:0 R:0 B:2 L:10];
  [_titleLabel setAttributedString:[[NSAttributedString alloc] initWithString:title attributes:_titleAttrs()]];

  [_subtitleLabel setAttributedString:[[NSAttributedString alloc] initWithString:subtitle attributes:_subtitleAttrs()]];

  self.toolTip = title;
}

- (void)setItem:(DEWelcomeWindowSidebarItem *)item
{
  _item = item;

  [item
    matchTemplate:^(
      NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSString *_Nonnull key) {
      [self _updateUIForTemplates:icon title:title andSubtitle:subtitle];
    }
    file:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSURL *_Nonnull url) {
      [self _updateUIForFiles:title andSubtitle:subtitle];
    }
    tab:NULL];
}

@end

#pragma mark - DEWelcomeWindowFileItemView

@implementation DEWelcomeWindowFileItemView {
  DEWelcomeWindowFileView *_cellView;
}

- (void)loadView
{
  _cellView = [DEWelcomeWindowFileView new];
  _cellView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  self.view = _cellView;
}

- (void)setItem:(DEWelcomeWindowSidebarItem *)item
{
  _item = item;
  _cellView.item = item;
}

@end
