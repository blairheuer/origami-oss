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

/// A view that displays an error state with an SF Symbol icon, title, and detail message.
/// Used to indicate invalid JSON when switching from Text to Table tab.
@interface DEJErrorView : NSView

/// Shows the error view with the given error.
- (void)showError:(NSError *)error;

/// Hides the error view.
- (void)hide;

@end

NS_ASSUME_NONNULL_END
