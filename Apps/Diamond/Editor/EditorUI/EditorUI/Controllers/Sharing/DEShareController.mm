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

#import "DEShareController.h"

#import <DEView/DEView.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <EditorUtils/NSURL+ExternalRoutes.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/NSTimer+DEWeakTarget.h>

#import "DEShareDestination.h"
#import "DEShareDestinationProvider.h"

static const CGFloat kDEToolbarExportLiveBadgeDiameter = 5.0f;
static const CGFloat kDEToolbarExportLiveBadgeYOffset = 3.5f;
static const CGFloat kDEToolbarExportLiveBadgeExtraYOffset = 4.5f;
static const CGFloat kDEToolbarExportLiveBadgeXOffset = 27.5f;
static const CGFloat kDENoShareDestinationViewWidth = 248.0f;
static const CGFloat kDENoShareDestinationViewHeight = 81.0f;
static const CGFloat kDENoShareDestinationTextViewInset = 10.0f;

@interface DEShareController () <NSMenuDelegate> {
  NSMutableArray *_shareProviders;
  NSTimer *_minimumDisplayTimer;

  BOOL _minimumDisplayDurationHit;
  BOOL _taskFinished;

  NSMenu *_menu;

  NSView *_oldExportButtonView;

  NSMapTable<DEShareDestination *, id<DEShareDestinationProvider>> *_shareDestinationToProviderMapping;

  NSImageView *_liveBadgeImageView;
}
@end

@implementation DEShareController

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _shareProviders = [NSMutableArray new];
  _shareDestinationToProviderMapping = [NSMapTable weakToWeakObjectsMapTable];

  return self;
}

- (void)addDestinationProvider:(id<DEShareDestinationProvider>)provider
{
  [_shareProviders addObject:provider];
}

- (NSMenu *)shareMenu
{
  const auto menu = [NSMenu new];
  __block BOOL hasPreviousDestinations = NO;
  [_shareProviders enumerateObjectsUsingBlock:^(id<DEShareDestinationProvider> obj, NSUInteger idx, BOOL *stop) {
    const auto validDestinations = [obj provideShareDestinationsForShareController:self];
    if (validDestinations.count == 0) {
      return;
    }

    // Only add a seperator if the last block of destinations contained items
    if (idx > 0 && hasPreviousDestinations) {
      [menu addItem:NSMenuItem.separatorItem];
    }

    if (const auto sectionTitle = [obj titleForShareController:self]) {
      [menu addItemWithTitle:sectionTitle action:NULL keyEquivalent:@""];
    }

    for (DEShareDestination *destination in validDestinations) {
      [self->_shareDestinationToProviderMapping setObject:obj forKey:destination];

      NSMenuItem *child = [NSMenuItem new];
      child.title = destination.title;
      child.target = self;
      child.action = @selector(shareInvoked:);
      child.representedObject = destination;
      child.state = destination.isSelected ? NSControlStateValueOn : NSControlStateValueOff;
      if (destination.toolTip.length) {
        child.toolTip = destination.toolTip;
      }

      [menu addItem:child];
    }

    hasPreviousDestinations = YES;
  }];

  if (menu.numberOfItems == 0) {
    [menu addItem:[self _noShareDestinationsMenuItem]];
  }

  _menu = menu;

  return menu;
}

- (NSMenuItem *)_noShareDestinationsMenuItem
{
  const CGRect frame = CGRectMake(0, 0, kDENoShareDestinationViewWidth, kDENoShareDestinationViewHeight);

  NSMenuItem *const item = [NSMenuItem new];
  DEView *const view = [[DEView alloc] initWithFrame:frame];
  NSTextView *const textView = [NSTextView new];
  textView.drawsBackground = NO;
  textView.editable = NO;
  textView.selectable = YES;

  NSString *const infoStr = NSLocalizedString(
    @"Share or mirror a prototype on your device by connecting to the Origami Live app.\nLearn more\u2026", nil);
  NSMutableAttributedString *const attrString = [[NSMutableAttributedString alloc]
    initWithString:infoStr
        attributes:@{
          NSFontAttributeName : [NSFont systemFontOfSize:13 weight:NSFontWeightRegular],
          NSForegroundColorAttributeName : NSColor.textColor,
        }];

  const NSRange linkRange = [infoStr rangeOfString:@"Learn more\u2026"];
  [attrString addAttribute:NSLinkAttributeName
                     value:[NSURL websiteURL:@"/documentation/workflow/PreviewSharing.html"]
                     range:linkRange];

  [textView setLinkTextAttributes:@{
    NSUnderlineStyleAttributeName : @(NSUnderlineStyleNone),
    NSCursorAttributeName : [NSCursor pointingHandCursor],
    NSForegroundColorAttributeName : [NSColor systemBlueColor],
  }];
  [textView.textStorage setAttributedString:attrString];
  textView.frame = CGRectInset(view.bounds, kDENoShareDestinationTextViewInset, kDENoShareDestinationTextViewInset);

  [view addSubview:textView];
  [item setView:view];

  return item;
}

- (void)shareInvoked:(NSMenuItem *)sender
{
  DEShareDestination *destination = sender.representedObject;
  if (destination.target) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    [destination.target performSelector:destination.action withObject:destination];
#pragma clang diagnostic pop
  }
}

#pragma mark - UI Feedback

// NOTE: We currently do not show the title.
- (void)startShareOperationWithTitle:(NSString *)title
{
  // Skip if the export button is already swapped, which means that we are already showing progress.
  if (_oldExportButtonView != nil) {
    return;
  }

  _minimumDisplayDurationHit = NO;
  _taskFinished = NO;
  [_minimumDisplayTimer invalidate];

  _oldExportButtonView = self.exportToolbarItem.view;

  // Wrap so we can center visually where the button would be
  DEView *wrapper = [[DEView alloc] initWithFrame:CGRectMake(0, 0, _oldExportButtonView.bounds.size.width, 16)];
  NSProgressIndicator *indicator = [NSProgressIndicator new];
  indicator.style = NSProgressIndicatorStyleSpinning;
  indicator.controlSize = NSControlSizeSmall;
  [indicator sizeToFit];
  // Center in wrapper
  indicator.frame = (CGRect) {{CGRectGetMidX(wrapper.bounds) - (indicator.bounds.size.width / 2),
                               CGRectGetMidY(wrapper.bounds) - (indicator.bounds.size.height / 2)},
                              indicator.bounds.size};
  [wrapper addSubview:indicator];
  self.exportToolbarItem.view = wrapper;
  [indicator startAnimation:nil];

  _minimumDisplayTimer = [NSTimer scheduledTimerWithTimeInterval:1
                                                      weakTarget:self
                                                        selector:@selector(_minimumTimeTicked:)
                                                        userInfo:nil
                                                         repeats:NO];
}

- (void)completeShareOperation
{
  _taskFinished = YES;
  [self _hideShareOperationUI];
}

- (void)_minimumTimeTicked:(NSTimer *)timer
{
  _minimumDisplayDurationHit = YES;
  [self _hideShareOperationUI];
}

- (void)_hideShareOperationUI
{
  // Only clear if we are done and have hit the minimum duration.
  if (!_minimumDisplayDurationHit || !_taskFinished) {
    return;
  }

  // Do not swap back if already swapped back; avoids repeated calls clearing out the original button.
  if (_oldExportButtonView == nil) {
    return;
  }

  // Swap back to original export button.
  self.exportToolbarItem.view = _oldExportButtonView;

  _oldExportButtonView = nil;
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  if ([menuItem.representedObject isKindOfClass:DEShareDestination.class]) {
    const auto provider = [_shareDestinationToProviderMapping objectForKey:menuItem.representedObject];
    if ([provider conformsToProtocol:@protocol(NSMenuItemValidation)]) {
      return [(id<NSMenuItemValidation>)provider validateMenuItem:menuItem];
    }
  }
  return YES;
}

- (void)realDevicesConnected
{
  NSImage *const image = [self.class bundleImageNamed:@"toolbar_export_live_badge"];
  [image setTemplate:YES];
  self.exportToolbarItem.image = image;
  [self addLiveBadgeToBaseView:self.exportToolbarItem.view];
}

- (void)addLiveBadgeToBaseView:(NSView *)view
{
  NSImage *liveBadgeImage =
    [[NSImage alloc] initWithSize:NSMakeSize(kDEToolbarExportLiveBadgeDiameter, kDEToolbarExportLiveBadgeDiameter)];
  [liveBadgeImage lockFocus];
  NSBezierPath *circlePath = [NSBezierPath
    bezierPathWithOvalInRect:NSMakeRect(0, 0, kDEToolbarExportLiveBadgeDiameter, kDEToolbarExportLiveBadgeDiameter)];
  [[NSColor deCoreBlue] setFill];
  [circlePath fill];
  [liveBadgeImage unlockFocus];

  CGFloat yOffset = kDEToolbarExportLiveBadgeYOffset;
  if (@available(macOS 26.0, *)) {
    // Tahoe toolbar layout requires a larger Y offset
    yOffset += kDEToolbarExportLiveBadgeExtraYOffset;
  }

  _liveBadgeImageView = [[NSImageView alloc]
    initWithFrame:NSMakeRect(
                    kDEToolbarExportLiveBadgeXOffset, yOffset, liveBadgeImage.size.width, liveBadgeImage.size.height)];
  [_liveBadgeImageView setImage:liveBadgeImage];
  [view addSubview:_liveBadgeImageView];
}

- (void)realDevicesDisconnected
{
  NSImage *const image = [self.class bundleImageNamed:@"toolbar_export"];
  [image setTemplate:YES];
  self.exportToolbarItem.image = image;

  [_liveBadgeImageView removeFromSuperview];
}

- (BOOL)hasValidDestination
{
  __block BOOL hasValidDestination = NO;
  [_shareProviders enumerateObjectsUsingBlock:^(id<DEShareDestinationProvider> obj, NSUInteger idx, BOOL *stop) {
    const auto validDestinations = [obj provideShareDestinationsForShareController:self];
    if (validDestinations.count > 0) {
      hasValidDestination = YES;
      return;
    }
  }];

  return hasValidDestination;
}

@end
