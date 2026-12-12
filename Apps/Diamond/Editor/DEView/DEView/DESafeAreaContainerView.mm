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

#import "DESafeAreaContainerView.h"

#import <DEView/DESafeAreaObserver.h>

@implementation DESafeAreaContainerView {
  DESafeAreaObserver *_observer;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _automaticallyAdjustsSafeAreaInsets = YES;
  }
  return self;
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow
{
  [super viewWillMoveToWindow:newWindow];
  if (!_observer) {
    auto __weak weakSelf = self;
    _observer = [[DESafeAreaObserver alloc] initWithChangedCallback:^(__unused NSEdgeInsets newSafeAreaInsets) {
      if (auto strongSelf = weakSelf) {
        [strongSelf setNeedsLayout];
      }
    }];
  }
  _observer.enabled = (_automaticallyAdjustsSafeAreaInsets && newWindow != nil);
}

- (void)setAutomaticallyAdjustsSafeAreaInsets:(BOOL)automaticallyAdjustsSafeAreaInsets
{
  if (_automaticallyAdjustsSafeAreaInsets == automaticallyAdjustsSafeAreaInsets) {
    return;
  }
  _automaticallyAdjustsSafeAreaInsets = automaticallyAdjustsSafeAreaInsets;
  _observer.enabled = (_automaticallyAdjustsSafeAreaInsets && self.window != nil);
}

- (void)layout
{
  [super layout];
  [self _layoutViewsWithInsets:self.safeAreaInsets];
}

- (void)_layoutViewsWithInsets:(NSEdgeInsets)insets
{
  for (NSView *subview in self.subviews) {
    subview.frame = CGRectMake(insets.left,
                               insets.top,
                               self.bounds.size.width - (insets.left + insets.right),
                               self.bounds.size.height - (insets.top + insets.bottom));
    [subview setNeedsLayout:YES];
  }
}

@end
