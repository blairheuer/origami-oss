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

#import "DYTabViewItem.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYTabViewItem

- (instancetype)initWithView:(DEView *)view title:(NSString *)title image:(NSImage *)image
{
  // Wrap properties in a view controller.
  DYTabViewChildController *const viewController = [[DYTabViewChildController alloc] init];
  viewController.title = title;
  viewController.view = view;

  return [self initWithViewController:viewController image:image];
}

- (instancetype)initWithViewController:(__kindof DYTabViewChildController *)viewController image:(NSImage *)image
{
  self = [super init];
  if (self) {
    _viewController = viewController;
    _image = image;
  }
  return self;
}

@end

NS_ASSUME_NONNULL_END
