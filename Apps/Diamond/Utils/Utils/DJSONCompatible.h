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

#import <Utils/DJSONTypes.h>

NS_ASSUME_NONNULL_BEGIN

/// Conform to this class to support transforming to/from JSON.
@protocol DJSONCompatible <NSObject>

/// Returns an instance of the given object from the provided JSON object.
+ (nullable instancetype)fromJSON:(JSONObj *)json withError:(NSError **)error;

/// Returns the JSON object that represents the given object.
- (nullable JSONObj *)toJSONWithError:(NSError **)error;

@end

/// Returns an array with instances of the given object type from the JSON array.
/// Note that if any object fails to be converted, this will return nil.
NSArray<id<DJSONCompatible>> *_Nullable DJSONArrayToObjects(JSONArr *const jsonArr,
                                                            _Nonnull const Class klass,
                                                            NSError **outError);

/// Returns a JSON array with the JSON objects that represent the given objects.
/// Note that if any object fails to be converted, this will return nil.
JSONArr *_Nullable DJSONArrayFromObjects(NSArray<id<DJSONCompatible>> *objects, NSError **outError);

/// Returns an error for a missing key in the JSON data.
NSError *DJSONErrorMissingKey(const Class klass, NSString *const key);

/// Returns an error for a invalid value in the JSON data.
NSError *DJSONErrorInvalidValue(const Class klass, NSString *const key, id value);

NS_ASSUME_NONNULL_END
