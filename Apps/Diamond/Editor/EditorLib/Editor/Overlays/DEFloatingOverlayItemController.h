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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This controller should be subclassed when custom overlay views want to hook into the overlay system.
 This controller is responsible for owning the view, and handling events.
 This object will usually be created and owned by the floating overlay window
 */
@interface DEFloatingOverlayItemController : NSResponder

@property (nonatomic, strong) NSView *view;

/**
 This will be called before the view property is used. It can be subclassed to create the view lazily or the
 view property can be set during initialization, making this method no-op
 */
- (void)loadView;

/**
 Calling this causes the view to be removed as an overlay and the controller instance to be released
 */
- (void)dismissOverlayItem NS_REQUIRES_SUPER;

@end

NS_ASSUME_NONNULL_END
