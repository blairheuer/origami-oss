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

#import "DEInspectorCanvasEditorDataRowController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDimensionAutocompletePortController.h>
#import <EditorLib/DEGenericAutocompleteVectorPortController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorAutocompleteTextField.h>
#import <Inspector/DEInspectorRow.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorVectorActions.h"

using namespace diamond::engine;

@interface DEInspectorCanvasEditorDataRowController () <NSTextFieldDelegate, DEInspectorAutocompleteTextFieldResponder>
@end

static NSUInteger kMetaDataRowComponentCount = 2;

@implementation DEInspectorCanvasEditorDataRowController {
  DEValueFormatter *_formatter;
  DEValue *_value;
  DECanvasEditorPropertyType _canvasEditorDataProperty;
}

static DETypeInfo *_typeInfoFromCanvasPropertyType(const DECanvasEditorPropertyType canvasProperty)
{
  switch (canvasProperty) {
    case DECanvasEditorPropertyNone:
      DECReportMustFix(@"This method should never be called with none property, please verify your intent.");
      NS_FALLTHROUGH;
    case DECanvasEditorPropertyPosition:
      return [DETypeInfo typeInfoWithType:DEValueType::VEC2 subtype:DEValueSubtypeFromString(@"Position")];
    case DECanvasEditorPropertySize:
      return [DETypeInfo typeInfoWithType:DEValueType::DIMENSION_VEC2 subtype:DEValueSubtypeFromString(@"Size")];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasEditorPropertyType, canvasProperty);
  }
}

static id<DEAutocompleteVectorPortController>
_portControllerFromCanvasPropertyType(const DECanvasEditorPropertyType canvasProperty)
{
  switch (canvasProperty) {
    case DECanvasEditorPropertyPosition:
      return [DEGenericAutocompleteVectorPortController new];
    case DECanvasEditorPropertySize:
      return [DEDimensionAutocompletePortController new];
    case DECanvasEditorPropertyNone:
      DECReportMustFix(@"This method should never be called with none property, please verify your intent.");
      return [DEGenericAutocompleteVectorPortController new];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasEditorPropertyType, canvasProperty);
  }
}

- (void)_buildTextFields
{
  NSArray<NSString *> *labels = [_portController subportLabelsForTypeInfo:_typeInfo];
  NSMutableArray<DEInspectorAutocompleteTextField *> *textFields = [NSMutableArray new];
  for (NSUInteger i = 0; i < kMetaDataRowComponentCount; i++) {
    DEInspectorAutocompleteTextField *field = [[DEInspectorAutocompleteTextField alloc] initWithFrame:CGRectZero];
    field.delegate = self;
    DEValueScrubbingGestureRecognizer *recognizer =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
    [field addGestureRecognizer:recognizer];

    field.autoCompleteOptions =
      [_portController autocompleteOptionsForLayer:YES
                                          inLayout:NO
                                      supportsAuto:_canvasEditorDataProperty == DECanvasEditorPropertySize];

    field.units = labels[i] ?: @"";
    [textFields addObject:field];
  }
  _textFields = [textFields copy];
  [_row setValues:_textFields canPublishComponents:NO];
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
                    canvasPropertyType:(DECanvasEditorPropertyType)canvasProperty
{
  self = [super initWithPortController:_portControllerFromCanvasPropertyType(canvasProperty)
                         contentLayout:[DEInspectorRowContentDefaultLayout new]];
  if (!self) {
    return nil;
  }
  _formatter = valueFormatter;
  _canvasEditorDataProperty = canvasProperty;
  _typeInfo = _typeInfoFromCanvasPropertyType(canvasProperty);
  [self _buildTextFields];
  return self;
}

- (void)onValueChange:(DEValue *)value
{
  _value = value;
  if (DECanvasEditorPropertySize == _canvasEditorDataProperty) {
    _componentValues = {{.componentValue = [DEValue valueWithDimension:value.dimensionVec2Value.x],
                         .displayValue = [DEValue valueWithDimension:value.dimensionVec2Value.x]},
                        {.componentValue = [DEValue valueWithDimension:value.dimensionVec2Value.y],
                         .displayValue = [DEValue valueWithDimension:value.dimensionVec2Value.y]}};
  } else {
    _componentValues = {{.componentValue = [DEValue valueWithFloat:value.floatVec2Value.x],
                         .displayValue = [DEValue valueWithFloat:value.floatVec2Value.x]},
                        {.componentValue = [DEValue valueWithFloat:value.floatVec2Value.y],
                         .displayValue = [DEValue valueWithFloat:value.floatVec2Value.y]}};
  }

  [self updateTextFieldsAfterValueChanges];
}

- (DECanvasEditorPropertyType)canvasEditorDataProperty
{
  return _canvasEditorDataProperty;
}

#pragma mark - Updating Value Helpers

- (void)updateValuesWithComponents:(std::vector<DEInspectorAutocompleteValue> &)components
                    componentIndex:(NSUInteger)index
                             field:(DEInspectorAutocompleteTextField *)field
                            option:(std::optional<DEInspectorAutocompleteOption>)option
               overrideMixedValues:(BOOL)overrideMixedValues
{
  // no-op if we pass an invalid index or field here
  if (!field || index == NSNotFound) {
    return;
  }

  // Mutate our current component value based on the field value + option
  auto &component = components[index];

  // If we are mixed and we haven't flagged that we want to update this value then we should abort. This is for cases where we've focused a field
  // and clicked out of it. In some cases we want to update that value but if we are mixed we don't, otherwise ALL the layers we have selected will update
  if (component.isMixed && !overrideMixedValues) {
    return;
  }

  DEValue *_Nullable newValue = component.componentValue;
  newValue = [_portController updatedValueWithCurrent:newValue
                                          stringValue:field.value
                                   autocompleteOption:option
                                       valueFormatter:_formatter];

  if (newValue) {
    _value = [_value valueBySettingComponent:index toValue:newValue];
    component.updateWithValue(newValue);
    [[self de_sendAction] onValueChange:_value rowController:self];
    [_portController trackEventUpdateValue:_value
                                  forPorts:[self.ports map:^(DEPortModel *portModel) {
                                    return @(portModel.identifier);
                                  }]];
  }
}

- (void)updateField:(DEInspectorAutocompleteTextField *)field
       subportIndex:(NSUInteger)index
         components:(const std::vector<DEInspectorAutocompleteValue> &)valueComponents
{
  const auto &autocompleteValue = valueComponents[index];
  DEValue *single = autocompleteValue.displayValue;

  // Set our new values and the color based on if this is an autocompleted value or bound
  // See if we need to convert to a string or not
  if (single.type == DEValueType::STRING) {
    field.value = single.stringValue;
  } else {
    field.value = [_portController stringValueForValue:single];
  }

  field.editable = autocompleteValue.isEditable;
}

- (void)onPortsChange
{
}

- (void)onParentLayoutEnabledChange
{
}

- (void)onPortBindingsChange
{
}

- (void)onValuesChange:(nonnull NSDictionary<NSNumber *, DEValue *> *)values
{
}

- (BOOL)rowControllerHandlesMultipleSelection
{
  return NO;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row
{
  return NO;
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return NO;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  return NO;
}

- (BOOL)canClickComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  return NO;
}

@end
