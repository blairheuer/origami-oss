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

#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEButton.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPulse : DEButton <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

- (NSColor *)borderColorForState:(DEControlState)state;
- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)backgroundColorForState:(DEControlState)state;
- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)dotColorForState:(DEControlState)state;
- (void)setDotColor:(NSColor *)color forState:(DEControlState)state;

@property (nonatomic, strong) NSColor *pulseColor;

@property (nonatomic, readwrite, assign) BOOL mixed;

@end

NS_ASSUME_NONNULL_END
