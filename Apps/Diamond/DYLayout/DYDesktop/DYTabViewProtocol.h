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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

@class DYContainer;

/// Protocol for views used in DYTabViewController to implement if we want to size the tab
/// based on the computed size of the view.
@protocol DYTabViewProtocol <NSObject>

/// Must expose the root DYContainer so that we can get the computed size from it.
@property (nonatomic, readonly, strong) DYContainer *root;

@end

NS_ASSUME_NONNULL_END
