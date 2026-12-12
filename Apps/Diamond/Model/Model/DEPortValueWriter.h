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

#import <Model/DEIdentifier.h>

@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 An object conforming to this protocol can be used to write port values.
 */
@protocol DEPortValueWriter <NSObject>

/**
 Writes a port value, in the current state for a given port identifier

 @param value The value to write to the port
 @param port The port identifier to write to.
 */
- (void)writeValue:(DEValue *)value forPort:(DEIdentifier)port;

/**
 Writes a port value for a specific component (e.g. X), in the current state for a given port identifier

 @param value The value to write to the port, this should be JUST the component value
 @param component The component to write to
 @param port The port identifier to write to.
 */
- (void)writeValue:(DEValue *)value component:(NSUInteger)component forPort:(DEIdentifier)port;

/**
 Writes a value for a port in a specified range (e.g. for Attributed Text)

 @param value The value to write to the port
 @param component The component to write to
 @param port The port identifier to write to.
 @param range The range to set this value on.
 */
- (void)writeValue:(DEValue *)value forPort:(DEIdentifier)port component:(NSUInteger)component onRange:(NSRange)range;

@end

NS_ASSUME_NONNULL_END
