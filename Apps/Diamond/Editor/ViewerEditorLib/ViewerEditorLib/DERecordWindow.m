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

#import "DERecordWindow.h"

@implementation DERecordWindow

@synthesize canBecomeKeyWindow;

- (instancetype)initWithContentRect:(NSRect)contentRect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backingStoreType
                              defer:(BOOL)flag
{
  self = [super initWithContentRect:contentRect styleMask:style backing:backingStoreType defer:flag];
  if (!self) {
    return nil;
  }

  self.opaque = NO;
  self.backgroundColor = [NSColor clearColor];
  self.hasShadow = YES;
  self.collectionBehavior = NSWindowCollectionBehaviorFullScreenAuxiliary;
  self.level = NSStatusWindowLevel;

  return self;
}

- (void)setContentView:(__kindof NSView *)contentView
{
  // Wrap content view in another view so that we can put a corner radius on it (which
  // would not be respected by the vibrancy view).
  contentView.appearance = [NSAppearance appearanceNamed:NSAppearanceNameVibrantDark];

  NSView *contentViewWrapper = [[NSView alloc] initWithFrame:contentView.frame];

  contentViewWrapper.wantsLayer = YES;
  contentViewWrapper.layer.backgroundColor = [NSColor colorWithWhite:72. / 255. alpha:1].CGColor;
  contentViewWrapper.layer.cornerRadius = 4;
  contentViewWrapper.layer.masksToBounds = YES;

  [contentViewWrapper addSubview:contentView];
  [super setContentView:contentViewWrapper];
}

#pragma mark - Positioning

- (void)repositionInScreenRect:(NSRect)screenRect
{
  const CGFloat minBottomSpacing = 20.;

  CGSize contentSize = self.contentView.frame.size;

  [self setFrameTopLeftPoint:(NSPoint) {
                               screenRect.origin.x + (screenRect.size.width - contentSize.width) / 2,
                               screenRect.origin.y + contentSize.height + minBottomSpacing,
                             }];
}

@end
