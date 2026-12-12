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

@protocol DELoginToolbarButton;

NS_ASSUME_NONNULL_BEGIN

@protocol DELoginToolbarButtonDelegate <NSObject>

/// The button changed and must be recreated with `-buttonWithHeight:`.
- (void)loginToolbarButtonShouldReload:(id<DELoginToolbarButton>)loginToolbarButton;

@end

/// Provides the account button on the right side of the editor toolbar.
@protocol DELoginToolbarButton <NSObject>

@property (nullable, nonatomic, weak) id<DELoginToolbarButtonDelegate> delegate;

- (NSButton *)buttonWithHeight:(CGFloat)height;

@end

NS_ASSUME_NONNULL_END
