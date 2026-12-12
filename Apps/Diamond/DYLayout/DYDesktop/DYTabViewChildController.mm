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

#import "DYTabViewChildController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYTabViewChildController+Internal.h>
#import <DYDesktop/DYTabViewProtocol.h>
#import <DYDesktop/DYView.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DYTabViewChildController {
  DYContainer *_root;
  DYSize *_tabSize;
}

@dynamic view;

- (void)setView:(NSView *)view
{
  if (auto *const tabViewProtocol = DESafeCastToProtocol(view, DYTabViewProtocol)) {
    // If view uses layout, then wrap in a container that we can set to the specified tab
    // view controller size and get the computed size from the root layout node.
    DEReportMustFixIf(tabViewProtocol.root.parent, @"Tab shouldn't have a parent node.");
    _root = tabViewProtocol.root;
    [self _updatePreferredContentSize];
  } else {
    // Not using layout on view, so just sync size to preferred content size.
    self.preferredContentSize = view.frame.size;
  }
  [super setView:view];
}

- (void)setTabSize:(DYSize *)tabSize
{
  DSetterReturnIfEqualObjects(_tabSize, tabSize);
  _tabSize = tabSize;
  [self _updatePreferredContentSize];
}

- (void)_updatePreferredContentSize
{
  // If using layout, then update size on root and update preferred content size.
  if (_root && _tabSize) {
    _root.size = _tabSize;
    self.preferredContentSize = [_root rootSizeComputingIfNecessary];
  }
}

- (void)viewDidLayout
{
  // Layout may have been due to the computed size changing.
  [self _updatePreferredContentSize];
}

@end

NS_ASSUME_NONNULL_END
