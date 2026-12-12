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

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <diamond/text/DTParseFont.h>

@class DEPatchInstance;
@class DEPortModel;
@class DEValue;

typedef NS_ENUM(NSUInteger, DETextFormatAction) {
  DETextFormatActionBold,
  DETextFormatActionItalics,
  DETextFormatActionUnderline,
};

/**
 Checks that all values on a given port on a text layer are set to 'ON'

 @param textLayer the patch model for the text layer
 @param portModel the port that holds the property
 @param range the range to check if available
 @param portValues a dictionary from where to grab all the current values needed for the check.
 @param ^validatorBlock This block will return a boolean for each given value.
 @return a boolean indicating if all values met the validationBlock condition, if only one value does not, then returns false.
 */
BOOL isTextPortOnForAllValues(const DEPatchInstance *textLayer,
                              const DEPortModel *port,
                              const NSRange &range,
                              const NSDictionary<NSNumber *, DEValue *> *portValues,
                              BOOL (^validatorBlock)(DEValue *val));

/**
 returns the fontValue after applying a FontTrait using textAttributes where available or just the fontPort

 @param textLayer the patch model for the text layer
 @param portModel the port that holds the property
 @param range the range of action to apply the traits
 @param portValues a dictionary from where to grab all the current values needed.
 @param ^fontTraitsBlock This block will passes the current FontTrait and expects as a return the updated FontTrait to be set.
 @return the value and the port model that corresponds to that in case there's a reference to text attributes.
 */
std::pair<DEValue *, DEPortModel *>
valueAndPortByApplyingTextTraitsOnTextLayer(const DEPatchInstance *textLayer,
                                            const DEPortModel *port,
                                            const NSRange &range,
                                            const NSDictionary<NSNumber *, DEValue *> *portValues,
                                            FontTraits (^fontTraitsBlock)(FontTraits fontTraits));

/**
 returns the value after applying a a format action using textAttributes where available or just the single port

 @param textLayer the patch model for the text layer
 @param portModel the port that holds the property
 @param range the range of action to apply the traits
 @param portValues a dictionary from where to grab all the current values needed.
 @return the value and the port model that corresponds to that in case there's a reference to text attributes.
 */
std::pair<DEValue *, DEPortModel *>
valueAndPortByApplyingTextFormat(const DEPatchInstance *textLayer,
                                 const NSRange &range,
                                 const NSDictionary<NSNumber *, DEValue *> *portValues,
                                 const DETextFormatAction formatAction);
