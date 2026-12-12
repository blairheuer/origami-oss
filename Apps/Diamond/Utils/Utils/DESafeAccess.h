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
#import <Utils/DPair.h>

NS_ASSUME_NONNULL_BEGIN


#ifdef __cplusplus
extern "C" {
#endif

id _Nullable DESafeCastToClassUnsafeInternal(id _Nullable value, Class expectedClass);

id _Nullable DESafeCastToProtocolUnsafeInternal(id _Nullable value, Protocol *expectedProtocol);

#define DESafeCastToClass(value_, class_) ((class_ *_Nullable)DESafeCastToClassUnsafeInternal((value_), [class_ class]))

#define DESafeCastToProtocol(value_, protocol_)                                                                        \
  ((id<protocol_> _Nullable)DESafeCastToProtocolUnsafeInternal((value_), @protocol(protocol_)))

#define DESafeCastToClassAndProtocol(value_, class_, protocol_)                                                        \
  ((class_<protocol_> *_Nullable)DESafeCastToClassUnsafeInternal(                                                      \
    DESafeCastToProtocolUnsafeInternal((value_), @protocol(protocol_)), [class_ class]))

#define DE_SAFE_ACCESS_CONCAT_IMPL(value_, suffix_) value_##suffix_
#define DE_SAFE_ACCESS_CONCAT(value_, suffix_) DE_SAFE_ACCESS_CONCAT_IMPL(value_, suffix_)
#define DE_SAFE_CALL_BLOCK_IMPL(block_, line_, ...)                                                                    \
  do {                                                                                                                 \
    __typeof__(block_) const DE_SAFE_ACCESS_CONCAT(deSafeBlock_, line_) = (block_);                                    \
    if (DE_SAFE_ACCESS_CONCAT(deSafeBlock_, line_) != nil) {                                                           \
      DE_SAFE_ACCESS_CONCAT(deSafeBlock_, line_)(__VA_ARGS__);                                                         \
    }                                                                                                                  \
  } while (0)

#define DESafeCallBlock(block_, ...) DE_SAFE_CALL_BLOCK_IMPL(block_, __LINE__, __VA_ARGS__)

NSString *_Nullable DESafeString(id _Nullable value);

BOOL DESafeBool(id _Nullable value);

NSNumber *_Nullable DESafeNumber(id _Nullable value);

/// Similar to above, but this can parse both strings as numbers and true numbers
NSNumber *_Nullable DESafeNumberFromNumberOrString(id _Nullable value, BOOL allowsFloats);

NSDictionary *_Nullable DESafeDictionary(id _Nullable value);

/**
 This will try to safely traverse down the dictionary for each item in the key path until we either find nil, or a result.
 E.g. if key path is "data.results.item" this code will safely try to do value[@"data"][@"results"][@"item"]
 */
NSDictionary *_Nullable DESafeDictionaryForKeyPath(id _Nullable value, NSString *keyPath);

NSArray *_Nullable DESafeArray(id _Nullable value);

NSString *_Nullable DESafelyExtractKeyWithString(id _Nullable value, NSString *key);

BOOL DESafelyExtractKeyWithBool(id _Nullable value, NSString *key);

NSArray<NSString *> *_Nullable DESafelyExtractKeyWithArrayOfStrings(id _Nullable value, NSString *key);

DPair<NSNumber *, NSNumber *> *_Nullable DESafelyExtractVec2FromDictionary(id _Nullable dictionary);

#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
