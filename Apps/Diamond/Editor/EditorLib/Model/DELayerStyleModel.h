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

@class DEPatchInstance;
@class DEPortModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@interface DELayerStyleModel : NSObject

/**
 Creates a DELayerStyleModel object.

 @param layerModel The layer whose style we want to copy.
 @param portValues A dictionary containing the values of the style.
 @return an instance of DELayerStyleModel
 */
+ (instancetype)layerStyle:(DEPatchInstance *)layerModel portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues;

+ (instancetype)styleFromSerializedDictionary:(NSDictionary *)serializedDictionary;

- (NSDictionary *)serializedStyleValues;

- (NSDictionary<NSNumber *, DEValue *> *)styleValues;

/**
 Inspect a Layer properties to match with the ones stored in the style and enumerates the ones that are matched.

 @param layerModel the Patch to inspect
 @param enumerationBlock a block that will return all the matched ports with the respective value.
 */
- (void)matchStylePropertiesToPatch:(DEPatchInstance *)layerModel
                   enumerationBlock:(void (^)(DEPortModel *port, DEValue *value))enumerationBlock;

- (BOOL)isEqualToLayerStyleInfo:(DELayerStyleModel *)other;

@end

NS_ASSUME_NONNULL_END
