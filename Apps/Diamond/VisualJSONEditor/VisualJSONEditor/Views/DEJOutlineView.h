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
 * NSOutlineView subclass for the Visual JSON Editor.
 *
 * This view disables animations for expand/collapse operations and
 * provides hooks for keyboard handling.
 */
@interface DEJOutlineView : NSOutlineView <NSMenuItemValidation>

/// Expand item bypassing the fast collapse optimization - calls super directly.
/// Used for bulk operations like Expand All where the fast path causes state issues.
- (void)standardExpandItem:(nullable id)item expandChildren:(BOOL)expandChildren;

/// Collapse item bypassing the fast collapse optimization - calls super directly.
/// Used for bulk operations like Collapse All where the fast path causes state issues.
- (void)standardCollapseItem:(nullable id)item collapseChildren:(BOOL)collapseChildren;

@end

NS_ASSUME_NONNULL_END
