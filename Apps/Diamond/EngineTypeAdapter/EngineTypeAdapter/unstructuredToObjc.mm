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

#import "unstructuredToObjc.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/DResourceReference.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DESafeAccess.h>

namespace diamond::engine {
static bool isEq(const char *a, const char *b)
{
  return std::string(a) == std::string(b);
}

BOOL nsNumberIsBoolean(NSNumber *const n)
{
  const char *objCType = [n objCType];
  // @YES and @NO don't have the proper encoding
  // we compare with the underlying CFBoolean constants
  // which are equal to @YES and @NO
  return n == (void *)kCFBooleanTrue || n == (void *)kCFBooleanFalse || isEq(objCType, @encode(BOOL)) ||
    isEq(objCType, @encode(bool));
}

id objectFromUnstructured(const engine::Unstructured &unst)
{
  // Reuse the shared conversion function from objc_interop.h
  return diamond::unstructuredFromCppType(unst);
}

Unstructured unstructuredFromObject(id<NSObject> obj)
{
  if (JSONObj *const dictionary = DESafeDictionary(obj)) {
    __block Unstructured::Map umap;
    [dictionary enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull value, BOOL *_Nonnull stop) {
      umap[fromNSString(key)] = unstructuredFromObject(value);
    }];
    return engine::Unstructured(std::move(umap));
  } else if (JSONArr *const array = DESafeArray(obj)) {
    engine::Unstructured::Array uarr;
    uarr.reserve(array.count);
    for (id<NSObject> sub in array) {
      uarr.push_back(unstructuredFromObject(sub));
    }
    return engine::Unstructured(std::move(uarr));
  } else if (NSNumber *const n = DESafeNumber(obj); n != nil) {
    const char *objCType = [n objCType];
    if (nsNumberIsBoolean(n)) {
      return engine::Unstructured((Bool)[n boolValue]);
    } else if (isEq(objCType, @encode(long long int)) || isEq(objCType, @encode(int))) {
      return engine::Unstructured([n longLongValue]);
    } else if (isEq(objCType, @encode(unsigned long long int))) {
      return engine::Unstructured([n unsignedLongLongValue]);
    } else if (isEq(objCType, @encode(float)) || isEq(objCType, @encode(double))) {
      return engine::Unstructured([n doubleValue]);
    } else {
      DECReportMustFix(@"Invalid number in unstructured data: %@ %s", obj, objCType);
      return engine::Unstructured([n doubleValue]);
    }
  } else if (DResourceReference *const resourceReference = DESafeCastToClass(obj, DResourceReference)) {
    return engine::Unstructured(resourceReference.resourceReference);
  } else if (NSString *const str = DESafeString(obj)) {
    return engine::Unstructured(fromNSString(str));
  } else if (NSNull *const asNull = DESafeCastToClass(obj, NSNull); asNull != nil) {
    return engine::Unstructured::empty();
  } else {
    if (obj) {
      DECReportMustFix(@"Invalid object in unstructured data: %@", obj);
    }
    return engine::Unstructured::empty();
  }
}
} // namespace diamond::engine
