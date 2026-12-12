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

#pragma once

#import <utility>

#import <Model/DEIdentifier.h>
#import <Model/DIdentifierMutableDictionary.h>

@class DEPatchInstance;
@class DEPortModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 Using the receiver as a text layer, it creates a map with the current values from the attributed properties.

 @param patchInstance a Text Layer
 @param portValues a dictionary to lookup from values where available, otherwise will use the port defaults
 @return a map with the property id and values.
 */
NSDictionary<NSNumber *, DEValue *> *
currentTextAttributesMap(const DEPatchInstance *patchInstance,
                         const NSDictionary<NSNumber *, DEValue *> *_Nullable changedPortValues,
                         const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues);

/**
 Pushes a new value to update the current text attributes.
 On an empty text attribute, creates a new one with the current values and then pushes the new value.

 @param value of the attribute to be added
 @param portModel the port that holds the property on the attribute to change
 @param patchInstance the recipient of the text attribute change
 @param range The range of action on the value to push the attribute
 @param portValues a dictionary from where to grab all the current values needed when working with an empty text attributes.
 @return a pair consisting on the new value and the port identifier to update
 */
std::pair<DEValue *, DEPortModel *>
textAttributesWithPortIDFromValue(DEValue *value,
                                  const DEPortModel *portModel,
                                  const DEPatchInstance *patchInstance,
                                  const NSRange &range,
                                  const NSDictionary<NSNumber *, DEValue *> *_Nullable changedPortValues,
                                  const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues);

/**
 With the proper setter block pushes a newe value to update the current text attributes.

 @param value of the attribute to be added
 @param portModel the port that holds the property on the attribute to change
 @param patchInstance the recipient of the text attribute change
 @param portValues a dictionary from where to grab all the current values needed when working with an empty text attributes.
 @param range he range of action on the value to push the attribute
 @param ^setterBlock This block will be executed to set the new value on the corresponding port which might not be the initiatior port.
 */
void updateTextAttributeValue(DEValue *value,
                              DEPortModel *portModel,
                              DEPatchInstance *patchInstance,
                              const NSRange &range,
                              const NSDictionary<NSNumber *, DEValue *> *_Nullable portValues,
                              const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues,
                              void (^setterBlock)(DEValue *sVal, DEPortModel *sPort, DEPatchInstance *sPatch));

NS_ASSUME_NONNULL_END
