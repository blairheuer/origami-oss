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

#import "DEBottomHUDContainerViewController.h"

#import <DEView/DESafeAreaContainerView.h>
#import <EditorUtils/DEAnimationDriver.h>
#import <EditorUtils/DEAnimationFloatInterpolator.h>
#import <EditorUtils/DEAnimationTimeline.h>
#import <EditorUtils/DEAnimationTimingCubicEaseOut.h>
#import <EditorUtils/DEDurationAnimationTrack.h>
#import <Utils/NSTimer+DEWeakTarget.h>

#import "DEBottomHUDResizeHandleView.h"
#import "DEBottomHUDStatusBarView.h"
#import "DEBottomHUDViewController.h"

static const CGFloat DEBottomHUDDrawerDefaultHeight = 330.0;
static const CGFloat DEBottomHUDDrawerMinHeight = 150.0;
static const CGFloat DEBottomHUDDrawerMaxHeight = 600.0;
static const CGFloat DEBottomHUDResizeHandleHeight = 6.0;
static NSString *const kDEDrawerHeightTimelineKey = @"drawerHeight";

@interface DEBottomHUDContainerViewController () <DEBottomHUDResizeHandleViewDelegate>
@end

@implementation DEBottomHUDContainerViewController {
  NSViewController *_primaryViewController;
  DEBottomHUDViewController *_bottomHUDViewController;
  NSTimer *_animationTimer;
  DEAnimationDriver<NSString *> *_animationDriver;
  DESafeAreaContainerView *_drawContainerView;

  DEBottomHUDResizeHandleView *_resizeHandleView;
  CGFloat _currentDrawerHeight;
  CGFloat _userDrawerHeight; // Persist the user's preferred height for future expansions
  BOOL _isDrawerExpanded;
}

- (instancetype)initWithPrimaryViewController:(NSViewController *)primaryViewController
                                     surfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _primaryViewController = primaryViewController;
  _bottomHUDViewController = [[DEBottomHUDViewController alloc] initWithSurfaces:surfaces];
  _animationDriver = [DEAnimationDriver new];

  _resizeHandleView = [[DEBottomHUDResizeHandleView alloc] initWithFrame:NSZeroRect];
  _resizeHandleView.delegate = self;
  _resizeHandleView.hidden = !_isDrawerExpanded;
  _userDrawerHeight = DEBottomHUDDrawerDefaultHeight;
  _currentDrawerHeight = _isDrawerExpanded ? _userDrawerHeight : 0.0;

  return self;
}

- (void)loadView
{
  self.view = [DEView new];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  [self addChildViewController:_primaryViewController];
  [self.view addSubview:_primaryViewController.view];

  _drawContainerView = [DESafeAreaContainerView new];
  [self.view addSubview:_drawContainerView];

  [self addChildViewController:_bottomHUDViewController];
  [_drawContainerView addSubview:_bottomHUDViewController.view];

  [self.view addSubview:_resizeHandleView];
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  const CGFloat bottomHUDHeight = DEStatusBarHeight + _currentDrawerHeight;
  const NSRect bounds = self.view.bounds;
  const CGFloat resizeHandleY = bounds.size.height - bottomHUDHeight - DEBottomHUDResizeHandleHeight;

  _primaryViewController.view.frame = NSMakeRect(0, 0, bounds.size.width, bounds.size.height - bottomHUDHeight);

  _drawContainerView.frame = NSMakeRect(0, bounds.size.height - bottomHUDHeight, bounds.size.width, bottomHUDHeight);
  _bottomHUDViewController.view.frame = _drawContainerView.bounds;

  _resizeHandleView.frame = NSMakeRect(0, resizeHandleY, bounds.size.width, DEBottomHUDResizeHandleHeight);
}

- (void)toggleDrawerForStatusBarView:(DEBottomHUDStatusBarView *)view
{
  _isDrawerExpanded = !_isDrawerExpanded;
  const CGFloat targetDrawerHeight = _isDrawerExpanded ? _userDrawerHeight : 0.0;

  // Check for duplicate animations (FAB pattern)
  if (DEAnimationTimeline *existing = _animationDriver[kDEDrawerHeightTimelineKey]) {
    const id<DEAnimationTrackDirect> track = existing[kDEDrawerHeightTimelineKey];
    if (track && fabs([track.toValue floatValue] - targetDrawerHeight) < 0.01f) {
      return; // Prevent conflicting animations
    }
  }

  // Always cancel before starting new animation
  [self _cancelTimelineWithIdentifier:kDEDrawerHeightTimelineKey];

  DEAnimationTimeline *const timeline = [DEAnimationTimeline new];
  timeline[kDEDrawerHeightTimelineKey] =
    [[DEDurationAnimationTrack alloc] initWithFromValue:@(_currentDrawerHeight)
                                                toValue:@(targetDrawerHeight)
                                               duration:0.3
                                         timingFunction:[DEAnimationTimingCubicEaseOut new]
                                           interpolator:[DEAnimationFloatInterpolator new]];
  [self _addTimeline:timeline withIdentifier:kDEDrawerHeightTimelineKey];

  _resizeHandleView.hidden = !_isDrawerExpanded;
}

- (void)showSurfaceAtIndex:(NSUInteger)index
{
  [_bottomHUDViewController.statusBarView.delegate statusBarView:_bottomHUDViewController.statusBarView
                                             didSelectTabAtIndex:index];
}

- (nullable NSViewController<DEBottomHUDSurface> *)selectedSurface
{
  return [_bottomHUDViewController selectedSurface];
}

- (BOOL)isDrawerExpanded
{
  return _isDrawerExpanded;
}

#pragma mark - Animation Helpers

- (void)_startAnimationTimer
{
  // If we have a current timer we can skip
  if (_animationTimer.isValid) {
    return;
  }
  _animationTimer = [NSTimer scheduledTimerWithTimeInterval:0.016
                                                 weakTarget:self
                                                   selector:@selector(_animationTicked:)
                                                   userInfo:nil
                                                    repeats:YES];
}

- (void)_cancelTimelineWithIdentifier:(NSString *)identifier
{
  [_animationDriver removeTimeline:identifier];
}

- (void)_addTimeline:(DEAnimationTimeline *)timeline withIdentifier:(NSString *)identifier
{
  [_animationDriver addTimeline:timeline forIdentifier:identifier];
  [self _startAnimationTimer];
}

- (void)_animationTicked:(NSTimer *)sender
{
  static NSInteger animationTickCount = 0;
  animationTickCount++;

  // Safety mechanism: force completion after too many ticks to prevent infinite loops
  if (animationTickCount > 100) {
    [sender invalidate];
    animationTickCount = 0;
    // Set final state
    _currentDrawerHeight = _isDrawerExpanded ? _userDrawerHeight : 0.0;
    [self.view setNeedsLayout:YES];
    return;
  }

  __block BOOL allFinished = YES;
  __block BOOL needsForceCompletion = NO;
  [_animationDriver tickWithUpdateBlock:^(NSString *identifier, DEAnimationTimeline *timeline) {
    if ([identifier isEqualToString:kDEDrawerHeightTimelineKey]) {
      _currentDrawerHeight = [timeline[kDEDrawerHeightTimelineKey].currentValue floatValue];

      // Get target value for tolerance checking (FAB pattern)
      const id<DEAnimationTrackDirect> track = timeline[kDEDrawerHeightTimelineKey];
      CGFloat targetHeight = [track.toValue floatValue];
      CGFloat tolerance = 0.5f; // Allow small precision errors
      BOOL isCloseToTarget = fabs(_currentDrawerHeight - targetHeight) < tolerance;

      // Force completion if we're close enough to target (cubic overshoot protection)
      if (isCloseToTarget && animationTickCount > 10) { // Allow some ticks before forcing
        _currentDrawerHeight = targetHeight; // Snap to exact target
        needsForceCompletion = YES;
      }
    }
    [self.view setNeedsLayout:YES];
    // If any timeline is still running then we need
    // to ensure the timer continues to tick
    if (!timeline.isDone && !needsForceCompletion) {
      allFinished = NO;
    }
  }];

  // Force completion if we detected tolerance-based completion
  if (needsForceCompletion) {
    [_animationDriver removeAllTimelines];
    allFinished = YES;
  }

  // Pause our animation timer if we don't need it
  if (allFinished) {
    [sender invalidate];
    animationTickCount = 0;
  }
}

#pragma mark - DEBottomHUDResizeHandleViewDelegate

- (void)resizeHandleView:(DEBottomHUDResizeHandleView *)view didDragWithDelta:(CGFloat)delta
{
  CGFloat newHeight = _currentDrawerHeight + delta;

  // Clamp to min/max bounds
  newHeight = MAX(DEBottomHUDDrawerMinHeight, MIN(DEBottomHUDDrawerMaxHeight, newHeight));

  _currentDrawerHeight = newHeight;
  _userDrawerHeight = newHeight;

  [self.view setNeedsLayout:YES];
}

- (void)resizeHandleViewDidEndDrag:(DEBottomHUDResizeHandleView *)view
{
  _userDrawerHeight = _currentDrawerHeight;
}

@end
