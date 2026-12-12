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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 A custom segmented control that has rounded corners (more like Tahoe style) and can also support
 attributed titles (and could easily support other customizations like individual selection colors)
 */
@interface DETahoeStyleSegmentedControl : NSSegmentedControl

D_INIT_AND_NEW_UNAVAILABLE

// Sets an attributed title for the given segment
- (void)setAttributedStringLabel:(NSAttributedString *)attributedStringValue forSegment:(NSUInteger)segment;

@end

NS_ASSUME_NONNULL_END
