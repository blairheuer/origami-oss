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

#import "DEEditorAttributedTextValueHelpers.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEModel.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary<NSNumber *, DEValue *> *
currentTextAttributesMap(const DEPatchInstance *patchInstance,
                         const NSDictionary<NSNumber *, DEValue *> *_Nullable changedPortValues,
                         const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues)
{
  NSMutableDictionary<NSNumber *, DEValue *> *tmpAttributesMap = [NSMutableDictionary new];

  static dispatch_once_t t;
  static NSArray<NSNumber *> *portsToFill;
  dispatch_once(&t, ^{
    NSMutableArray<NSNumber *> *ports = [@[ @(DELayerPortTag::Text) ] mutableCopy];
    for (const auto portTag : textAttributedPortTags()) {
      [ports addObject:@(portTag)];
    }
    portsToFill = [ports copy];
  });

  for (NSNumber *portNumberId in portsToFill) {
    DEPortModel *tmpPortModel = [patchInstance findInputPortWithTag:portNumberId.deIdentifierValue];
    tmpAttributesMap[portNumberId] = changedPortValues[@(tmpPortModel.identifier)] ?: baseStaticPortValues[tmpPortModel.identifier] ?: tmpPortModel.defaultValue;
  }

  return tmpAttributesMap;
}

std::pair<DEValue *, DEPortModel *>
textAttributesWithPortIDFromValue(DEValue *value,
                                  const DEPortModel *portModel,
                                  const DEPatchInstance *patchInstance,
                                  const NSRange &proposedRange,
                                  const NSDictionary<NSNumber *, DEValue *> *_Nullable changedPortValues,
                                  const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues)
{
  DEIdentifier referencePortTag = portModel.editorData.referencePortTag;
  // Find The portID associated with the reference port tag
  DEPortModel *attributesPort = [patchInstance findInputPortWithTag:referencePortTag];
  DEValue *attributesCurrentValue = changedPortValues[@(attributesPort.identifier)] ?: baseStaticPortValues[attributesPort.identifier] ?: attributesPort.defaultValue;

  NSDictionary<NSNumber *, DEValue *> *textAttributesValuesByPort;

  if (attributesCurrentValue.textAttributesValue == nil) {
    // Then we need to create a new attribute with all the current values
    textAttributesValuesByPort = currentTextAttributesMap(patchInstance, changedPortValues, baseStaticPortValues);
  }

  DEValue *updated;

  if (DELayerPortTag::Text == portModel.tag) {
    DEValue *currentStringValue = changedPortValues[@(portModel.identifier)] ?: baseStaticPortValues[portModel.identifier] ?: portModel.defaultValue;
    NSString *aString = currentStringValue.stringValue;
    NSString *bString = value.stringValue;

    // Determine if text has been added or removed at certan position.
    DETextAttributeAction action = DETextAttributeUpdateActionAdd;
    if (aString.length > bString.length) {
      action = DETextAttributeUpdateActionRemove;
      bString = aString;
      aString = value.stringValue;
    }

    // If the range is the maximum, clip it ot the current's maximum, not the global maximum.
    NSRange range = NSMakeRange(proposedRange.location, proposedRange.length);
    if (NSEqualRanges(range, DEMaxRange)) {
      NSUInteger loc = bString.length > 0 ? bString.length - 1 : 0;
      range = NSMakeRange(loc, 0);
    }

    NSUInteger length = bString.length - aString.length;
    NSUInteger location;
    if (action != DETextAttributeUpdateActionRemove) {
      location = range.location - length;
    } else {
      location = range.location;
    }

    updated = [attributesCurrentValue valueByUpdatingRange:NSMakeRange(location, length)
                                  currentTextAttributesMap:textAttributesValuesByPort
                                                    action:action];
  } else {
    updated = [attributesCurrentValue valueByAddingTextAttribute:value
                                        currentTextAttributesMap:textAttributesValuesByPort
                                                          forTag:portModel.tag
                                                         onRange:proposedRange];
  }

  std::pair<DEValue *, DEPortModel *> p(updated, attributesPort);
  return p;
}

void updateTextAttributeValue(DEValue *value,
                              DEPortModel *portModel,
                              DEPatchInstance *patchInstance,
                              const NSRange &range,
                              const NSDictionary<NSNumber *, DEValue *> *_Nullable changedPortValues,
                              const DIdentifierDictionary<DEValue *> *_Nullable baseStaticPortValues,
                              void (^setterBlock)(DEValue *sVal, DEPortModel *sPort, DEPatchInstance *sPatch))
{
  NSCParameterAssert(setterBlock);
  DEIdentifier referencePortTag = portModel.editorData.referencePortTag;

  if (referencePortTag != 0) {
    std::pair<DEValue *, DEPortModel *> p;
    p = textAttributesWithPortIDFromValue(
      value, portModel, patchInstance, range, changedPortValues, baseStaticPortValues);

    if (p.first == nil || p.second == nil) {
      // Something wen't wrong here. This is probably a bug at the callsite (maybe the referencePortTag should be 0?)
      DECReportMustFix(
        @"textAttributesWithPortIDFromValue returned nil for reference port tag %llu. This is likely a bug at the callsite!",
        referencePortTag);
    } else {
      // If we got valid outputs then call the setter to apply the attributes
      setterBlock(p.first, p.second, patchInstance);
    }
  }

  // At the end still update the old port for backwards compatibility.
  setterBlock(value, portModel, patchInstance);
}

NS_ASSUME_NONNULL_END
