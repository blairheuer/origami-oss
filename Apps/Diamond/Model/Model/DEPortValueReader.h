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

@class DEComponentInstance;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@protocol DEStaticPortValueReader <NSObject>

/**
 Returns the value statically set (if any) in the input port of a component instance. It will return nil if the input port
 has a connection, if it's using the default value or if such instances or port cannot be found.

 Note: this method only works for now with component instances since these follow the XOR scheme. Support for Builtin Instances
 will be added later.

 @param mainInputPort the input port *of the main*
 @param componentInstance the (component) instance from which you want to get the static values
 @param scope the scope in which this instance exists.
 */
- (nullable DEValue *)readStaticValueForMainInputPort:(DEPortModel *)mainInputPort
                                  ofComponentInstance:(DEComponentInstance *)componentInstance
                                              inScope:(DEPatchContainer *)scope;

@end

/**
 An object conforming to this protocol can be used to read port values
 */
@protocol DEPortValueReader <DEStaticPortValueReader>

/**
 Simple read method that will just read the value directly from the port specified.
 This doesn't include default values, and will return nil if the port doesn't have a set value

 @param port The port to read
 @param patch The patch that the port belongs to
 @return the value that has been set (or computed) for this port or the default port value.
 */
- (nullable DEValue *)readValueForPort:(DEPortModel *)port ofPatch:(DEPatchInstance *)patch;

/**
 Reads a component value of a port (e.g. Position X).

 @param port The port to read
 @param patch The patch that the port belongs to
 @param component The component to read - must be < DEMaxComponentCount
 @return the value that has been set (or computed) for this port or the default port value.
 */
- (nullable DEValue *)readValueForPort:(DEPortModel *)port
                               ofPatch:(DEPatchInstance *)patch
                             component:(NSUInteger)component;

/**
 Simple read method that will just read the value directly from the port specified.
 This doesn't include default values, and will return nil if the port doesn't have a set value

 @param portId The port identifier to read
 @return A value, or nil if no value has been set for this port
 */
- (nullable DEValue *)slowerReadValueForPortIdentifier:(DEIdentifier)portId;

/**
 Reads a component value of a port (e.g. Position X). This is slower because it must look up the corresponding DEPortModel and DEPatchModel.

 @param portId The port identifier to read
 @param component The component to read - must be < DEMaxComponentCount
 @return The component value, or nil if no value has been set on this port
 */
- (nullable DEValue *)slowerReadValueForPortIdentifier:(DEIdentifier)portId component:(NSUInteger)component;

@end

NS_ASSUME_NONNULL_END
