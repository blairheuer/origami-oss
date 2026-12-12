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

#import <TargetConditionals.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#else
#import <AppKit/AppKit.h>
#endif
#import <Foundation/Foundation.h>

#import <PreferencesCore/DEPreference.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPreference (Mutations)

/// Clears any set value so that the default will be used.
- (void)resetToDefault;

#pragma mark - Properties

#if TARGET_OS_OSX
@property (nonatomic, readwrite, strong) NSColor *colorValue;
#endif

@property (nonatomic, readwrite, assign) BOOL boolValue;
@property (nonatomic, readwrite, assign) NSUInteger unsignedIntegerValue;
@property (nonatomic, readwrite, copy) NSString *stringValue;

#pragma mark - Helpers

/// Returns the current value, wrapped in an object, if not an object.
- (id _Nullable)currentValue;

/// Returns a string of the current value. For printing/debugging purposes.
- (NSString *)printableValue;

/// Returns a block that can be called to set the current value, from an object.
@property (nonatomic, readonly, copy) void (^valueSetterBlock)(id _Nullable value);

@end

NS_ASSUME_NONNULL_END
