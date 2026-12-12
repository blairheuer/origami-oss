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
@class DYView;

/// Using this as your view controller will provide you with a root DYContainer that handles auto resizing out of the box.
///
/// NOTE: Please don't call override loadView on your derived class, you can use instead viewDidLoad or viewWillLoad to add your UI
/// But also don't forget to call super on those overrides.
@interface DYViewController : NSViewController

@property (nonatomic, readonly) DYContainer *root;
@property (nonatomic, readonly) DYView *mainView;
@property (nonatomic, strong) NSColor *backgroundColor;

@end

NS_ASSUME_NONNULL_END
