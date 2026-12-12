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

#import "DEInspectorShaderRowController.h"

#import <DEView/DEView.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <Inspector/DEInspectorButton.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorRowProtocol.h>
#import <Model/DEPatchModel.h>
#import <ViewUtils/DEBirdLoadingIndicator.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

using namespace diamond::inspector;

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kRowHeight = 28.0;
static const CGFloat kButtonLeftPadding = 12.0;
static const CGFloat kButtonRightPadding = 0.0;
static const CGFloat kLoadingIndicatorSize = 20.0;
static const CGFloat kLoadingIndicatorRightInset = 6.0;

#pragma mark - DEInspectorShaderRow

/**
 * Custom row view that displays a "Shader Code" button.
 * This is similar to DEInspectorLineDecoratorRow but displays a button instead of a line.
 */
@interface DEInspectorShaderRow : DEView <DEInspectorRow> {
  DEInspectorButton *_button;
  // DYLayout host overlaying the right side of the button for the busy indicator.
  DYContainerView *_loadingHost;
  DEBirdLoadingIndicator *_loadingIndicator;
}

@property (nullable, nonatomic, weak) id target;
@property (nonatomic, assign) SEL action;
@property (nonatomic, assign) BOOL loading;

@end

@implementation DEInspectorShaderRow

- (instancetype)init
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _button = [[DEInspectorButton alloc] initWithFrame:CGRectZero];
  _button.title = NSLocalizedString(@"Shader Code", @"Button to open shader editor");
  _button.titlePadding = NSEdgeInsetsMake(4, 12, 4, 12);
  _button.centerAlignTitle = YES;

  // Style the button
  [_button setBackgroundColor:palette::background(NO, NO) forState:DEControlStateNormal];
  [_button setBorderColor:palette::border(NO, NO) forState:DEControlStateNormal];
  [_button setBackgroundColor:palette::highlighted() forState:DEControlStateHighlighted];
  _button.titleColor = palette::text(NO, NO);

  [self addSubview:_button];

  // The Origami bird busy indicator, overlaid on the right edge of the button
  // while a shader generation runs in the background.
  _loadingIndicator = [DEBirdLoadingIndicator new];
  _loadingIndicator.useSmallAsset = YES;
  _loadingIndicator.size = CGSizeMake(kLoadingIndicatorSize, kLoadingIndicatorSize);
  [_loadingIndicator animateToTintColor:NSColor.systemIndigoColor duration:0];
  _loadingHost = [[DYContainerView alloc] initWithFrame:CGRectZero];
  [_loadingHost.root addChild:_loadingIndicator.layoutNode];
  _loadingHost.hidden = YES;
  [self addSubview:_loadingHost];

  return self;
}

- (void)setLoading:(BOOL)loading
{
  if (_loading == loading) {
    return;
  }
  _loading = loading;
  _loadingIndicator.loading = loading;
  _loadingHost.hidden = !loading;
  [self setNeedsLayout:YES];
}

- (void)setTarget:(nullable id)target
{
  _target = target;
  if (target && _action) {
    [_button addTarget:target action:_action forControlEvents:DEControlEventMouseUpInside];
  }
}

- (void)setAction:(SEL)action
{
  _action = action;
  if (_target && action) {
    [_button addTarget:_target action:action forControlEvents:DEControlEventMouseUpInside];
  }
}

#pragma mark - DEInspectorRow

- (CGFloat)requiredHeight
{
  return kRowHeight;
}

#pragma mark - Layout

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;
  const CGSize buttonSize = [_button sizeThatFits:bounds.size];

  _button.frame = CGRectMake(kButtonLeftPadding,
                             (CGRectGetHeight(bounds) - buttonSize.height) / 2.0,
                             CGRectGetWidth(bounds) - kButtonLeftPadding - kButtonRightPadding,
                             buttonSize.height);

  _loadingHost.frame = CGRectMake(CGRectGetMaxX(_button.frame) - kLoadingIndicatorSize - kLoadingIndicatorRightInset,
                                  (CGRectGetHeight(bounds) - kLoadingIndicatorSize) / 2.0,
                                  kLoadingIndicatorSize,
                                  kLoadingIndicatorSize);
}

@end

#pragma mark - DEInspectorShaderRowController

@implementation DEInspectorShaderRowController {
  DEInspectorShaderRow *_row;
  DEPatchInstance *_patchInstance;
}

- (instancetype)initWithPatchInstance:(DEPatchInstance *)patchInstance
{
  self = [super init];
  if (self) {
    _patchInstance = patchInstance;
    _row = [[DEInspectorShaderRow alloc] init];
    _row.target = self;
    _row.action = @selector(_onButtonClicked);
  }
  return self;
}

- (DEInspectorShaderRow *)row
{
  return _row;
}

- (DEIdentifier)patchIdentifier
{
  return _patchInstance.identifier;
}

- (void)setLoading:(BOOL)loading
{
  _row.loading = loading;
}

- (BOOL)loading
{
  return _row.loading;
}

- (void)_onButtonClicked
{
  if (_delegate && _patchInstance) {
    [_delegate shaderRowControllerDidRequestOpenEditor:_patchInstance];
  }
}

@end

NS_ASSUME_NONNULL_END
