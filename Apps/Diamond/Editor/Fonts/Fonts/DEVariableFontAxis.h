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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// A single OpenType variation axis of a font, as read from CoreText
/// (`CTFontCopyVariationAxes`).
@interface DEVariableFontAxis : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTag:(NSString *)tag
                displayName:(NSString *)displayName
               minimumValue:(double)minimumValue
               maximumValue:(double)maximumValue
               defaultValue:(double)defaultValue NS_DESIGNATED_INITIALIZER;

/// The 4-character OpenType axis tag (e.g. `wght`). Used verbatim as the key in
/// the emitted font-value Map, so the renderer resolves the same axis.
@property (nonatomic, readonly, copy) NSString *tag;

/// Human-readable axis name (e.g. `Weight`); used as the input port label.
@property (nonatomic, readonly, copy) NSString *displayName;

@property (nonatomic, readonly) double minimumValue;
@property (nonatomic, readonly) double maximumValue;
@property (nonatomic, readonly) double defaultValue;

@end

NS_ASSUME_NONNULL_END
