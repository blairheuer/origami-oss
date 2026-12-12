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

#import <optional>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEAutocompletePortController.h>
#import <EditorLib/DEAutocompleteVectorPortController.h>
#import <LayerHierarchyLib/DEInspectorRowControllers.h>
#import <Utils/DDefines.h>

@class DEInspectorAutocompleteTextField;
@class DEValueScrubbingGestureRecognizer;

NS_ASSUME_NONNULL_BEGIN

/**
 Depending on the PositionType port and layout there are some cases where we show "Auto" in this controller
 for X and Y components and we don't allow editing. This struct wraps that up so we can check if values are REALLY equal
 */
struct DEInspectorAutocompleteValue {
  DEValue *componentValue = nil;
  DEValue *displayValue = nil;
  BOOL isEditable = YES;
  BOOL isMixed = NO;

  inline bool operator==(const DEInspectorAutocompleteValue &rhs) const
  {
    return [componentValue isEqual:rhs.componentValue] && [displayValue isEqual:rhs.displayValue] &&
      isEditable == rhs.isEditable && isMixed == rhs.isMixed;
  }

  inline void updateWithValue(DEValue *value)
  {
    if (!isEditable) {
      DECReportMustFix(@"This can't be called when the value is not editable");
      return;
    }
    componentValue = value;
    displayValue = value;
    isMixed = NO;
  }
};

@interface DEInspectorAutocompleteVectorRowControllerBase
  : DEInspectorAbstractPortRowController <DEInspectorRowController> {
@protected
  NSArray<DEInspectorAutocompleteTextField *> *_textFields;
  id<DEAutocompleteVectorPortController> _portController;
  DETypeInfo *_typeInfo;
  std::vector<DEInspectorAutocompleteValue> _componentValues;
}

D_INIT_AND_NEW_UNAVAILABLE;

- (instancetype)initWithPortController:(id<DEAutocompleteVectorPortController>)portController
                         contentLayout:(id<DEInspectorRowContentLayout>)contentLayout NS_DESIGNATED_INITIALIZER;

- (void)updateTextFieldsAfterValueChanges;
- (void)updateField:(DEInspectorAutocompleteTextField *)field
       subportIndex:(NSUInteger)index
         components:(const std::vector<DEInspectorAutocompleteValue> &)valueComponents;
- (void)updateValuesWithComponents:(std::vector<DEInspectorAutocompleteValue> &)components
                    componentIndex:(NSUInteger)index
                             field:(DEInspectorAutocompleteTextField *)field
                            option:(std::optional<DEInspectorAutocompleteOption>)option
               overrideMixedValues:(BOOL)overrideMixedValues;
- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer;
- (void)autocompleteField:(DEInspectorAutocompleteTextField *)field
  didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option;
@end

NS_ASSUME_NONNULL_END
