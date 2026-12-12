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

#import <ViewUtils/DEButton.h>
#import <ViewUtils/DESizable.h>

extern const CGSize kPublishButtonSize;

@interface DEInspectorPublishPortButton : DEButton <DESizable>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readwrite, assign) BOOL published;
@property (nonatomic, readwrite, assign) BOOL wired;

- (NSColor *)backgroundColorForState:(DEControlState)state;
- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state published:(BOOL)published;

@end
