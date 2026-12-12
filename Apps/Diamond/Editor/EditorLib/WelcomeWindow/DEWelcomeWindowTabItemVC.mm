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

#import "DEWelcomeWindowTabItemVC.h"

#import <QuartzCore/QuartzCore.h>

#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYLabel.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DEEditorStatusHostView.h>
#import <EditorLib/DEWelcomeWindowCollectionContentVC.h>
#import <EditorLibSwift/EditorLibSwift-Swift.h>
#import <EditorUtils/DEPushAnimator.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DSetterDefines.h>
#import <WelcomeWindowCore/DEWelcomeWindowFilteredContentVM.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEWelcomeWindowTabItemVC () <DEWelcomeWindowViewNavigator, NSSearchFieldDelegate>

@property (nullable, nonatomic, copy) NSColor *tintColor;

@end

@implementation DEWelcomeWindowTabItemVC {
  NSImage *_icon;
  NSString *_iconName;
  DYContainer *_rootContainer;
  // Holds the "home" collection view always, and can present a controller containing the details page.
  NSViewController *_viewItemVC;

  DEWelcomeWindowCollectionContentVC *_controller;

  DEEditorStatusHostView *_toast;

  NSEvent *_eventMonitor;
}

- (instancetype)initWithCollectionVC:(DEWelcomeWindowCollectionContentVC *)controller
                               title:(NSString *)title
                            iconName:(NSString *)iconName
               withPreferencesButton:(BOOL)withPreferencesButton
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  controller.viewModel.rootNavigator = self;

  self.title = title;

  _viewItemVC = [NSViewController new];
  [self addChildViewController:_viewItemVC];

  const auto itemView = [DYView new];
  _rootContainer = [DYContainer newWithView:itemView];
  // We need to keep a weak reference to the controller so that we can
  // update the search text when the search field changes.
  __weak DEWelcomeWindowCollectionContentVC *weakController = controller;
  _controller = weakController;

  _iconName = [iconName copy];

  itemView.backgroundColor = [NSColor deWashLightest];
  self.tintColor = [NSColor fbeAccentColor];

  _rootContainer.direction = DYContainerDirectionVertical;
  _rootContainer.alignment = DYAlignmentTopLeft;
  _rootContainer.verticalSpacing = [DYSpacing Fixed:16];
  _rootContainer.size = [DYSize fromCGSize:CGSizeZero];
  _rootContainer.paddings = [DYEdgeInsets Top:32];

  // horizontal stack of title & components button
  DYContainer *titleContainer = [DYContainer newWithView:[DYView new]];
  titleContainer.direction = DYContainerDirectionHorizontal;
  titleContainer.alignment = DYAlignmentTopLeft;
  titleContainer.paddings = [DYEdgeInsets Horizontal:40];
  titleContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  titleContainer.horizontalSpacing = [DYSpacing Between];

  const auto titleNode =
    [DYNode newWithView:[[DYLabel alloc]
                          initWithAttributedString:[[NSAttributedString alloc]
                                                     initWithString:title
                                                         attributes:@{
                                                           NSFontAttributeName : NSFont.fbeWelcomeWindowTabHeaderFont,
                                                         }]]];

  titleNode.size = [DYSize Same:DYDimension.Auto];
  [titleContainer addChild:titleNode];

  // Create search field/node
  _searchField = [NSSearchField new];
  _searchField.delegate = self;
  _searchField.placeholderString = NSLocalizedString(@"Search", @"Placeholder for component store search field");
  const auto searchNode = [DYNode newWithView:(id<DYViewProtocol>)_searchField];
  searchNode.size = [DYSize W:[DYDimension Fixed:220] H:[DYDimension Fixed:20]];

  [_searchField setAction:@selector(_handleSearch:)];
  [_searchField setTarget:self];

  // Create a container for the right side elements (search and preferences)
  const auto rightSideContainer = [DYContainer newWithView:[DYView new]];
  rightSideContainer.direction = DYContainerDirectionHorizontal;
  titleContainer.alignment = DYAlignmentRight;
  rightSideContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  rightSideContainer.margins = [DYEdgeInsets Right:4]; // Compensate for titleView's paddingHorizontal

  [rightSideContainer addChild:searchNode];

  if (withPreferencesButton) {
    DYImageButton *preferencesButton = [[DYImageButton alloc] initWithImage:[NSImage imageNamed:@"components_gear"]];

    preferencesButton.target = self;
    preferencesButton.action = @selector(openComponentsPreferences);

    [preferencesButton.image setTemplate:YES];
    preferencesButton.bordered = NO;

    const auto btnNode = [DYNode newWithView:preferencesButton];
    btnNode.margins = [DYEdgeInsets Left:16];
    btnNode.size = [DYSize Same:[DYDimension Fixed:20]];
    [rightSideContainer addChild:btnNode];
  }

  [titleContainer addChild:rightSideContainer];
  [_rootContainer addChild:titleContainer];

  const auto mainNode = [DYNode newWithView:(id<DYViewProtocol>)controller.view];
  mainNode.size = [DYSize W:[DYDimension Grow] H:[DYDimension Grow]];

  [_rootContainer addChild:mainNode];

  _viewItemVC.view = itemView;
  self.view = [DYView new];
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self.view addSubview:_viewItemVC.view];
  return self;
}

- (void)viewWillLayout
{
  [super viewWillLayout];
  [_toast setFrameBasedOnParentFrame:self.view.frame];
  [_searchField.cell resetSearchButtonCell];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  // This ensures that resizing of the view, will update the size of view
  const CGSize s = self.view.frame.size;
  _rootContainer.size = [DYSize fromCGSize:s];
  [_rootContainer setNeedsLayout];
}

- (NSImage *)icon
{
  return _icon;
}

#pragma mark - Getters & Setters

- (void)setTintColor:(nullable NSColor *)tintColor
{
  DSetterReturnIfEqualObjects(_tintColor, tintColor);
  _tintColor = tintColor;

  if (tintColor == nil) {
    _icon = [NSImage imageNamed:_iconName];
  } else {
    _icon = [[NSImage imageNamed:_iconName] tintWithColor:tintColor];
  }
}

- (void)openComponentsPreferences
{
  [_delegate openComponentsPreferences];
}

#pragma mark - DEWelcomeWindowViewNavigator

- (void)presentDetailsController:(nonnull NSViewController *)viewController
{
  _searchField.enabled = NO;
  id animator = [DEPushAnimator new];
  [self presentViewController:viewController animator:animator];
}

- (void)dismissDetailsController:(nonnull NSViewController *)viewController
{
  _searchField.enabled = YES;
  [self dismissViewController:viewController];
}

- (void)showToastWithMessage:(NSString *)message
{
  _toast = [DEEditorStatusHostView newWithMessage:message];

  [self.view addSubview:_toast];
  [_toast setFrameBasedOnParentFrame:self.view.frame];

  CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
  animation.duration = 0.3;
  animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
  animation.fromValue = @0;
  animation.toValue = @1;
  [_toast.layer addAnimation:animation forKey:@"fadeIn"];

  // monitor events so we can close the editor status if clicked outside of it
  _eventMonitor = [NSEvent
    addLocalMonitorForEventsMatchingMask:(NSEventMaskLeftMouseDown)
                                 handler:^(NSEvent *event) {
                                   NSPoint localPointToScreen =
                                     [event.window convertPointToScreen:event.locationInWindow];
                                   NSRect pointInWindow = [self->_toast convertRect:self->_toast.bounds toView:nil];
                                   NSRect editorStatusRect = [self->_toast.window convertRectToScreen:pointInWindow];
                                   if (!NSPointInRect(localPointToScreen, editorStatusRect)) {
                                     [self dismissEditorStatus];
                                   }
                                   return event;
                                 }];
}

- (void)dismissEditorStatus
{
  if (_toast != nil) {
    [self hideEditorStatus:_toast];

    // stop monitoring click events once the status is closed
    if (_eventMonitor != nil) {
      [NSEvent removeMonitor:_eventMonitor];
      _eventMonitor = nil;
    }
    _toast = nil;
  }
}

- (void)_handleSearch:(id)sender
{
  [_controller updateSearchText:_searchField.stringValue];
}

#pragma mark - NSSearchFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  if ([notification.object isEqual:_searchField]) {
    [self _handleSearch:_searchField];
  }
}

- (void)hideEditorStatus:(DEEditorStatusHostView *)editorStatus
{
  if (editorStatus) {
    [CATransaction begin];
    CABasicAnimation *animation = (CABasicAnimation *)[_toast.layer animationForKey:@"fadeOut"];
    if (!animation) {
      animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
      animation.fillMode = kCAFillModeForwards;
      animation.duration = 0.3;
      animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
      animation.fromValue = @1;
      animation.toValue = @0;
      animation.removedOnCompletion = NO;
      [_toast.layer addAnimation:animation forKey:@"fadeOut"];
    }
    [CATransaction commit];
  }
}

@end

NS_ASSUME_NONNULL_END
