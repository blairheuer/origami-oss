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
#import <Model/DEPortValueReader.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>
@protocol DEMainLookup;

NS_ASSUME_NONNULL_BEGIN

/// A DEStaticPortValueReader that reads from a dictionary of values
@interface DEDictionaryBasedStaticPortValueReader : NSObject <DEStaticPortValueReader>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithStaticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                          mainLookup:(id<DEMainLookup>)mainLookup NS_DESIGNATED_INITIALIZER;

@end

/// A DEStaticPortValueReader that accounts for a delta of values added and removed
@interface DEDeltaStaticPortValueReader : NSObject <DEStaticPortValueReader>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithBaseStaticPortValueReader:(id<DEStaticPortValueReader>)baseStaticPortValueReader
                                  portValuesAdded:(NSDictionary<NSNumber *, DEValue *> *)portValuesAdded
                                portValuesRemoved:(NSSet<NSNumber *> *)portValuesRemoved
                                       mainLookup:(id<DEMainLookup>)mainLookup NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
