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

#import "DEWelcomeWindowOpenFileView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPushButton.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

@implementation DEWelcomeWindowOpenFileView

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  self.root.alignment = DYAlignmentLeft;
  self.root.paddings = [DYEdgeInsets T:0 R:0 B:0 L:21];

  const auto openFileButton = [DYPushButton buttonWithTitle:@"" target:self action:@selector(clickHandler:)];
  openFileButton.attributedTitle = [[NSAttributedString alloc]
    initWithString:NSLocalizedString(@"Open an Origami file\u2026",
                                     @"Button allowing to open arbitrary origami file from the welcome screen")
        attributes:@{
          NSFontAttributeName : NSFont.fbeWelcomeWindowOpenFileFont,
          NSForegroundColorAttributeName : NSColor.fbeAccentColor
        }];
  openFileButton.bordered = NO;

  DYNode *btnNode = [DYNode newWithView:openFileButton];
  btnNode.margins = [DYEdgeInsets Top:-8];

  [self.root addChild:btnNode];

  [self addGestureRecognizer:[[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clickHandler:)]];

  return self;
}

- (void)clickHandler:(id)sender
{
  [self.delegate welcomeWindowOpenFileViewDidOpen:self];
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSizeMake(availableSize.width, 42.);
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end
