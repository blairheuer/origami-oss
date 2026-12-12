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

#import "DEInspectorAutocompleteVectorRowController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorAutocompleteTextField.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorRow.h>
#import <Model/DECommonPorts.h>
#import <Model/DEInspectorLayerPortLayoutInfo.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue+Dependency.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorScrollUtils.h"
#import "DEInspectorVectorActions.h"

using namespace diamond::engine;
using namespace diamond::inspector;

@interface DEInspectorAutocompleteVectorRowController () <NSTextFieldDelegate,
                                                          DEInspectorAutocompleteTextFieldResponder>
@end

@implementation DEInspectorAutocompleteVectorRowController {
  DEValueFormatter *_formatter;
  NSUInteger _componentCount;
  NSDictionary<NSNumber *, DEValue *> *_values;
  DEInspectorLayerPortLayoutInfo *_layerPortInfo;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
                        portController:(id<DEAutocompleteVectorPortController>)portController
                         contentLayout:(id<DEInspectorRowContentLayout>)contentLayout
{
  self = [super initWithPortController:portController contentLayout:contentLayout];
  if (!self) {
    return nil;
  }
  _formatter = valueFormatter;
  return self;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
                        portController:(id<DEAutocompleteVectorPortController>)portController
{
  return [self initWithValueFormatter:valueFormatter
                       portController:portController
                        contentLayout:[DEInspectorRowContentDefaultLayout new]];
}

- (BOOL)rowControllerHandlesMultipleSelection
{
  // This controller does some custom multiple selection logic so return YES here
  return YES;
}

- (void)onValueChange:(DEValue *)value
{
  // Because we returned YES from -rowControllerHandlesMultipleSelection this will only be called for single selection
  // We can simplify code later on if we put this in the same values dictionary that we use for multiple selection
  _values = @{@(self.ports.firstObject.identifier) : value};
  _componentValues = [self _mapValueToComponents:value];
  [self updateTextFieldsAfterValueChanges];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _componentValues = [self _mapValuesToComponents:values];
  _values = values;
  [self updateTextFieldsAfterValueChanges];
}

- (void)onNullValueChange
{
  _componentValues = [self _mapNullValueToComponents];
  _values = @{@(self.ports.firstObject.identifier) : [DEValue nullValue]};
}

- (std::vector<uint8_t>)_dependencyVector
{
  return self.ports.firstObject.typeInfo.dependencyVector;
}

- (BOOL)_isComponentDependent:(NSUInteger)component
{
  DEPortModel *model = self.ports.firstObject;
  DEValue *value = _values[@(model.identifier)];
  return [value isComponentDependent:component onType:model.typeInfo];
}

- (BOOL)_componentCanBeDependent:(NSUInteger)component
{
  DEPortModel *model = self.ports.firstObject;
  DEValue *value = _values[@(model.identifier)];
  auto dependencyVec = model.typeInfo.dependencyVector;
  if (dependencyVec.size() == DEValueTypeNumberOfComponents(value.type)) {
    return (dependencyVec[component] != component);
  }
  return NO;
}

- (void)onPortBindingsChange
{
  const BOOL entireBound = self.bindingInfo.isBoundToEntirePort;
  const BOOL delegated = self.bindingInfo.isDelegated;

  [_textFields enumerateObjectsUsingBlock:^(DEInspectorAutocompleteTextField *textField, NSUInteger idx, BOOL *stop) {
    BOOL bound = (entireBound || [self.bindingInfo isComponentBound:idx]);
    textField.editable = !bound && !delegated && self.isEditable;
    textField.backgroundColor = palette::bigSurBackground(bound, delegated);
    textField.borderColor = palette::bigSurBorder();

    BOOL enabled = self->_componentValues[idx].isEditable;
    if (enabled || bound || delegated) {
      textField.textColor = palette::text(bound, delegated, [self _isComponentDependent:idx]);
    } else {
      textField.textColor = palette::disabledText();
    }
  }];
}

- (void)onParentLayoutEnabledChange
{
  DEPortModel *port = self.ports.firstObject;
  DEPatchInstance *instance = [self.patchInfoDelegate patchInstanceForPort:self.ports.firstObject];

  BOOL layerWasEnabled = _layerPortInfo.layoutEnabled;

  _layerPortInfo = [[DEInspectorLayerPortLayoutInfo alloc] initWithPatchInstance:instance
                                                                         forPort:port
                                                                        provider:self.patchInfoDelegate];

  BOOL supportsAuto = _layerPortInfo.supportsAutosizing;
  // Update the autocomplete options for our text fields
  for (NSUInteger i = 0; i < _componentCount; i++) {
    DEInspectorAutocompleteTextField *field = _textFields[i];
    field.autoCompleteOptions = [_portController autocompleteOptionsForLayer:YES
                                                                    inLayout:self.parentLayoutEnabled
                                                                supportsAuto:supportsAuto];
  }

  if (layerWasEnabled != _layerPortInfo.layoutEnabled) {
    [self updateTextFieldsAfterValueChanges];
  }
}

- (void)onPortsChange
{
  _typeInfo = self.ports.firstObject.typeInfo;

  _componentCount = [_portController numberOfComponentsForTypeInfo:_typeInfo];
  if (_textFields.count != _componentCount) {
    // Rebuild the text fields
    NSMutableArray<DEInspectorAutocompleteTextField *> *textFields = [NSMutableArray new];
    for (NSUInteger i = 0; i < _componentCount; i++) {
      DEInspectorAutocompleteTextField *field = [[DEInspectorAutocompleteTextField alloc] initWithFrame:CGRectZero];
      field.delegate = self;

      DEValueScrubbingGestureRecognizer *recognizer =
        [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
      [field addGestureRecognizer:recognizer];

      [textFields addObject:field];
    }
    _textFields = [textFields copy];
    [_row setValues:_textFields canPublishComponents:YES];
  }

  // Update the units
  NSArray<NSString *> *labels = [_portController subportLabelsForTypeInfo:_typeInfo];
  for (NSUInteger i = 0; i < _componentCount; i++) {
    DEInspectorAutocompleteTextField *field = _textFields[i];
    field.units = labels[i] ?: @"";
  }
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row
{
  // Do not show publish button if would not show in base implementation.
  if (![super rowShouldShowPortPublishButton:row]) {
    return NO;
  }

  // Do not show publish button if any subport bound.
  const NSUInteger subportCount = _textFields.count;
  for (NSUInteger i = 0; i < subportCount; i++) {
    if ([self.bindingInfo isComponentBound:i]) {
      return NO;
    }
  }

  return YES;
}

- (BOOL)rowIsPartiallyPublished:(DEInspectorRow *)row
{
  return self.bindingInfo.isBound;
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return !self.bindingInfo.isBoundToEntirePort;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  return YES;
}

- (BOOL)canClickComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  return self.bindingInfo.isBoundToEntirePort || [self.bindingInfo isComponentBound:component];
}

#pragma mark - Multiple Selection Helpers

NS_INLINE DEInspectorAutocompleteValue
_autocompleteValueForValue(DEValue *value,
                           DEPortModel *port,
                           NSUInteger component,
                           NSUInteger componentCount,
                           BOOL multipleSelection,
                           id<DEInspectorRowControllerSubportValueDataSource> subportValueDataSource,
                           const std::vector<uint8_t> &dependencyVector)
{
  DEValue *single = [value resolveDependencyForComponent:component onType:port.typeInfo];
  DEInspectorAutocompleteValue v = {
    .componentValue = single,
    .displayValue = single,
  };

  // Overwrite our display value if we have a subport data source. This will ALWAYS be used to show the value in the UI, so it can be the same
  if (subportValueDataSource) {
    v.displayValue = [subportValueDataSource valueToDisplayForPort:port
                                                             value:single
                                                         component:component
                                                    componentCount:componentCount
                                                 multipleSelection:multipleSelection
                                                   valueIsEditable:&v.isEditable];
  }
  return v;
}

NS_INLINE std::vector<DEInspectorAutocompleteValue>
_autocompleteValueComponentsForValue(DEValue *value,
                                     DEPortModel *port,
                                     NSUInteger componentCount,
                                     BOOL multipleSelection,
                                     id<DEInspectorRowControllerSubportValueDataSource> subportValueDataSource,
                                     const std::vector<uint8_t> &dependencyVector)
{
  std::vector<DEInspectorAutocompleteValue> componentValuesForPort;
  for (NSUInteger i = 0; i < componentCount; i++) {
    componentValuesForPort.push_back(_autocompleteValueForValue(
      value, port, i, componentCount, multipleSelection, subportValueDataSource, dependencyVector));
  }
  return componentValuesForPort;
}

- (std::vector<DEInspectorAutocompleteValue>)_mapValueToComponents:(DEValue *)value
{
  DEReportWarningIfNot(self.ports.count == 1,
                       @"Expected to be called with single selection, but had %lu ports selected.",
                       self.ports.count);

  DEPortModel *model = self.ports.firstObject;
  return _autocompleteValueComponentsForValue(
    value, model, _componentCount, NO, self.subportValueDataSource, [self _dependencyVector]);
}

- (std::vector<DEInspectorAutocompleteValue>)_mapNullValueToComponents
{
  std::vector<DEInspectorAutocompleteValue> componentValues;
  for (NSUInteger i = 0; i < _componentCount; ++i) {
    DEInspectorAutocompleteValue newValue;
    newValue.componentValue = [DEValue nullValue];
    newValue.displayValue = newValue.componentValue;
    newValue.isMixed = NO;
    newValue.isEditable = self.isEditable;
    componentValues.push_back(newValue);
  }
  return componentValues;
}

- (std::vector<DEInspectorAutocompleteValue>)_mapValuesToComponents:(NSDictionary<NSNumber *, DEValue *> *)values
{
  DEReportMustFixIfNot(self.ports.count > 1,
                       @"Expected to be called with multiple selection, but had %lu ports selected.",
                       self.ports.count);

  // Here we want to enumerate all the ports and track equality per component. If they don't match we will use a different display value
  std::vector<DEInspectorAutocompleteValue> componentValues;
  for (DEPortModel *selectedPort in self.ports) {
    DEValue *wholeValue = values[@(selectedPort.identifier)];
    auto componentValuesForPort = _autocompleteValueComponentsForValue(
      wholeValue, selectedPort, _componentCount, YES, self.subportValueDataSource, [self _dependencyVector]);

    // If this port is the first one we are traversing then we can just set the components
    if (componentValues.empty()) {
      componentValues = componentValuesForPort;
    } else {
      // For every subsequent port we need to compare each component and work out if it's mixed or not
      for (NSUInteger i = 0; i < _componentCount; i++) {
        // Compare with the current value
        DEInspectorAutocompleteValue &current = componentValues[i];
        // We can short circuit if we are already in a mixed state for this component
        if (current.isMixed || !current.isEditable) {
          continue;
        }

        DEInspectorAutocompleteValue newValue = componentValuesForPort[i];

        // If ANY of our values are not editable we prevent editing as this is a weird experience/edge case.
        if (!newValue.isEditable) {
          current.isEditable = NO;
          current.displayValue = newValue.displayValue;
          continue;
        }

        // We only compare the display values, because that's what the user will see
        if (![current.displayValue isEqual:newValue.displayValue]) {
          // This value is now in a mixed state
          current.isMixed = true;
          if (current.isEditable) {
            current.displayValue = [DEValue mixedSelectionValueWithComponentCount:_componentCount];
          }
        }
      }
    }
  }
  return componentValues;
}

#pragma mark - Updating Value Helpers

- (NSDictionary<NSNumber *, DEValue *> *)_valuesAfterApplyingComponentValue:(DEValue *)value
                                                             componentIndex:(NSUInteger)index
{
  return [_values mapObjects:^id(NSNumber *key, DEValue *obj, BOOL *stop) {
    // Merge back in our edited component
    return [obj valueBySettingComponent:index toValue:value];
  }];
}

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

  BOOL forceUpdateOnComponents = NO;
  if (!newValue && [self _componentCanBeDependent:index]) {
    forceUpdateOnComponents = YES;
    newValue = _typeInfo.autoSentinelValue;
  }

  if (newValue) {
    // Enumerate all of our ports, apply the edit and then notify that ALL those values have changed
    _values = [self _valuesAfterApplyingComponentValue:newValue componentIndex:index];

    if (forceUpdateOnComponents) {
      // Only when we're deleting a component that has a dependency,
      // we need to update the values to display the correct dependency instead of the autoSentinel Value
      if (self.ports.count > 1) {
        _componentValues = [self _mapValuesToComponents:_values];
      } else {
        _componentValues = [self _mapValueToComponents:_values[@(self.ports.firstObject.identifier)]];
      }
    } else {
      component.updateWithValue(newValue);
      [_portController trackEventUpdateValue:newValue
                                    forPorts:[self.ports map:^(DEPortModel *portModel) {
                                      return @(portModel.identifier);
                                    }]];
    }

    [self notifyValuesChanged:[_values mapObjects:^id(NSNumber *key, DEValue *obj, BOOL *stop) {
            return newValue;
          }]
                 subportIndex:index
                rowController:self];
  }
}

- (void)notifyValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
               subportIndex:(NSUInteger)subportIndex
              rowController:(id<DEInspectorPortRowController>)rowController
{
  [[self de_sendAction] onValuesChanged:values subportIndex:subportIndex rowController:self];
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

  const BOOL bound = self.bindingInfo.isBoundToEntirePort || [self.bindingInfo isComponentBound:index];
  const BOOL delegated = self.bindingInfo.isDelegated;
  if (autocompleteValue.isEditable || bound || delegated) {
    field.textColor = palette::text(bound, delegated, [self _isComponentDependent:index]);
  } else {
    field.textColor = palette::disabledText();
  }
  field.editable = autocompleteValue.isEditable && !bound && self.isEditable;
}

@end
