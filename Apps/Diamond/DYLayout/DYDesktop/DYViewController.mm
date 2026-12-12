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

#import "DYViewController.h"

#import <DYLayout/DYLayout.h>

#import "DYView.h"

NS_ASSUME_NONNULL_BEGIN

@interface DYViewController ()
@end

@implementation DYViewController {
  DYView *_mainView;
  DYContainer *_rootNode;
}

- (void)loadView
{
  _mainView = [DYView new];
  _rootNode = [DYContainer newWithView:_mainView];
  // We need to add an extra level of indirection with mainView because self.view on the view controller
  // Is more or less managed by the system and we don't want to fight the OS.
  self.view = [DYView new];
  // This need to be set, otherwise when this view controller is used inside a popover, it does not resize correct
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self.view addSubview:_mainView];
}

- (DYContainer *)root
{
  if (!_rootNode) {
    // Make sure our view is loaded to configure our node
    [self view];
  }
  return _rootNode;
}

- (DYView *)mainView
{
  if (!_rootNode) {
    // Make sure our view is loaded to configure our node
    [self view];
  }
  return _mainView;
}

- (NSColor *)backgroundColor
{
  return [self _rootView].backgroundColor;
}

- (DYView *)_rootView
{
  return (DYView *)self.view;
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  [[self _rootView] setBackgroundColor:backgroundColor];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  // This ensures that resizing of the view, will update the size of view
  const CGSize s = self.view.frame.size;
  _rootNode.size = [DYSize fromCGSize:s];
  [_rootNode setNeedsLayout];
}

@end

NS_ASSUME_NONNULL_END
