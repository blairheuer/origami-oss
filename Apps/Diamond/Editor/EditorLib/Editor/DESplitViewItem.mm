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

#import "DESplitViewItem.h"

#import <Utils/DSetterDefines.h>

const CGFloat kDESplitViewItemUnconstrained = CGFLOAT_MAX;

// Used to monitor hidden status of views. NSSplitView sets the view to hidden when we collapse by dragging
static void *kDESplitViewKVOContext = &kDESplitViewKVOContext;
static NSString *const kDEHiddenKVOProperty = @"hidden";

@implementation DESplitViewItem {
  NSHashTable<id<DESplitViewItemObserver>> *_observers;
}

- (instancetype)initWithViewController:(NSViewController *)viewController identifier:(NSString *)identifier
{
  NSParameterAssert(viewController);
  NSParameterAssert(identifier);

  // Use the initializer of NSSplitViewItem
  self = [self.class splitViewItemWithViewController:viewController];
  if (!self) {
    return nil;
  }

  _observers = [NSHashTable weakObjectsHashTable];

  // Default to no constraints
  _minimumSize = kDESplitViewItemUnconstrained;
  _maximumSize = kDESplitViewItemUnconstrained;
  _preferredInitialSize = kDESplitViewItemUnconstrained;
  _identifier = [identifier copy];

  // Observe our views hidden status
  [self.viewController.view addObserver:self
                             forKeyPath:kDEHiddenKVOProperty
                                options:NSKeyValueObservingOptionNew
                                context:kDESplitViewKVOContext];

  return self;
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context
{
  if (context == kDESplitViewKVOContext && [keyPath isEqualToString:kDEHiddenKVOProperty]) {
    self.collapsed = [change[NSKeyValueChangeNewKey] boolValue];
  }
}

- (void)invalidate
{
  [self.viewController.view removeObserver:self forKeyPath:kDEHiddenKVOProperty context:kDESplitViewKVOContext];
}

- (void)setCollapsed:(BOOL)collapsed
{
  [super setCollapsed:collapsed];
  self.viewController.view.hidden = collapsed;
  for (id<DESplitViewItemObserver> observer in _observers) {
    [observer splitViewItem:self collapsedChanged:collapsed];
  }
}

- (CGFloat)computedInitialSize
{
  if (self.isCollapsed) {
    // If collapsed, it will have no initial size.
    return 0;
  } else if (self.preferredInitialSize != kDESplitViewItemUnconstrained) {
    // Not collapsed and preferred initial size specified, so use it.
    return self.preferredInitialSize;
  } else {
    // Default to the minimum size, which will default to zero.
    return self.minimumSize;
  }
}

#pragma mark - DESplitViewItemObserver

- (void)addObserver:(id<DESplitViewItemObserver>)observer
{
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DESplitViewItemObserver>)observer
{
  [_observers removeObject:observer];
}

@end
