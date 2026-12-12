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

#import "DJSONCompatible.h"

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSErrorDomain const DJSONErrorDomain = @"com.facebook.origami.json";
static const NSInteger kDJSONErrorGeneric = 0;
static const NSInteger kDJSONErrorMissingKey = 1;
static const NSInteger kDJSONErrorInvalidValue = 2;

static NSError *makeError(NSString *const localizedDescription, const NSInteger code = kDJSONErrorGeneric)
{
  return [NSError errorWithDomain:DJSONErrorDomain
                             code:code
                         userInfo:@ {NSLocalizedDescriptionKey : localizedDescription}];
}

NSArray<id<DJSONCompatible>> *_Nullable DJSONArrayToObjects(JSONArr *const jsonArr,
                                                            _Nonnull const Class klass,
                                                            NSError **outError)
{
  // Confirm that the provided class conforms to our DJSONCompatible protocol.
  if (![klass conformsToProtocol:@protocol(DJSONCompatible)]) {
    if (outError) {
      *outError = makeError(@"DJSONArrayToObjects given class that does not conform to DJSONCompatible.");
    }
    return nil;
  }

  NSError *error = nil;
  NSMutableArray<id<DJSONCompatible>> *const result = [NSMutableArray new];
  for (id rawObj in jsonArr) {
    // Make sure that the item is a JSONObj, which we need in order to convert.
    JSONObj *const jsonObj = DESafeCastToClass(rawObj, JSONObj);
    if (jsonObj == nil) {
      if (outError) {
        *outError = makeError(@"DJSONArrayToObjects saw item in array that was not a JSONObj.");
      }
      return nil;
    }

    // Convert the JSONObj into an object of the desired class.
    id asClassObj = [klass fromJSON:jsonObj withError:&error];
    if (asClassObj == nil || error) {
      if (outError) {
        if (error) {
          *outError = error;
        } else {
          *outError = makeError(@"DJSONArrayToObjects failed to convert from JSONObj to desired class.");
        }
      }
      return nil;
    }

    // Successfully converted, so add to results.
    [result addObject:asClassObj];
  }
  return [result copy];
}

JSONArr *_Nullable DJSONArrayFromObjects(NSArray<id<DJSONCompatible>> *objects, NSError **outError)
{
  NSError *error = nil;
  NSMutableArray<JSONObj *> *const result = [NSMutableArray new];
  for (id<DJSONCompatible> obj in objects) {
    JSONObj *const jsonObj = [obj toJSONWithError:&error];
    if (jsonObj == nil || error) {
      if (outError) {
        if (error) {
          *outError = error;
        } else {
          *outError = makeError(@"DJSONArrayFromObjects failed to convert from object to JSONObj.");
        }
      }
      return nil;
    }
    [result addObject:jsonObj];
  }
  return [result copy];
}

#pragma mark - Errors

NSError *DJSONErrorMissingKey(const Class klass, NSString *const key)
{
  NSString *const error =
    [NSString stringWithFormat:@R"(Missing key "%@" when converting JSON to %@.)", key, NSStringFromClass(klass)];
  return makeError(error, kDJSONErrorMissingKey);
}

NSError *DJSONErrorInvalidValue(const Class klass, NSString *const key, id value)
{
  NSString *const error = [NSString stringWithFormat:@R"(Invalid value "%@" for key "%@" when converting JSON to %@.)",
                                                     value,
                                                     key,
                                                     NSStringFromClass(klass)];
  return makeError(error, kDJSONErrorInvalidValue);
}

NS_ASSUME_NONNULL_END
