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
#import <vector>

#import <EditorLib/DEComponentPortController.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Model/DEValue.h>

@class DEValueFormatter;

/**
 There are now multiple places where we have an autocomplete text field based port that's backed by
 a value. This allows us to reuse a lot of the same view code and inject a controller to do the interop between view<->model

 This controller is for a single axis and the heavy work of grabbing the value for the axis and reforming the value is handled
 by a DEAutocompleteVectorPortController. This allows us to reuse the same logic when only showing a single axis version

 */
@protocol DEAutocompletePortController <DEComponentPortController>

#pragma mark - Updating Values

/**
 Takes in the current value, the string value of the text field and a possible autocomplete option if one is selected.
 This method can return nil if no suitable value can be inferred. For instance, if an non-parseable stringValue is passed in.

 @param current The current value
 @param typeInfo This is the current type info from the port.
 @param stringValue The current string representation of the field being edited
 @param autocompleteOption If an option is selected then it will be passed here, or else it will be std::nullopt
 @param valueFormatter An instance of the value formatter which can be used to format the stringValue as the appropriate type
 @return A new value, mutated based on the current value, the autocomplete option and the string value of the editing field
 */
- (nullable DEValue *)updatedValueWithCurrent:(DEValue *)current
                                  stringValue:(NSString *)stringValue
                           autocompleteOption:(std::optional<DEInspectorAutocompleteOption>)autocompleteOption
                               valueFormatter:(DEValueFormatter *)formatter;

#pragma mark - Autocomplete Options

/**
 Returns a list of valid autocomplete options based on some context. More context can be passed here if needed

 @param isLayer Whether this field is for a layer patch or not
 @param inLayout Whether this layer is inside a group with layout
 @param supportsAuto Whether this layer supports auto sizing or not
 @return A list of options that will be presented in the autocomplete dropdown
 */
- (std::vector<DEInspectorAutocompleteOption>)autocompleteOptionsForLayer:(BOOL)isLayer
                                                                 inLayout:(BOOL)inLayout
                                                             supportsAuto:(BOOL)supportsAuto;

#pragma mark - Scrubbing

/**
 Whether this value even supports scrubbing.

 @return YES or NO to enable/disable scrubbing
 */
- (BOOL)scrubbingSupported;

/**
 This is the type that should be used when scrubbing so we can scrub in the correct increments

 @param typeInfo This is the current type info from the port. It's up to the controller if it wants to return something else here
 @return The DETypeInfo instance describing how scrubbing should behave
 */
- (DETypeInfo *)scrubbingTypeForTypeInfo:(DETypeInfo *)typeInfo;

/**
 If an autocomplete option is selected then a port may choose to default this to 0

 @param value The current value, boxed as DEValue
 @return The initial value to start scrubbing from
 */
- (DEFloat)currentFloatValueForScrubbing:(DEValue *)value;

/**
 This should take the current floatValue and cast it back into the correct value type

 @param floatValue The current value after scrubbing
 @param dimensionValue The engine dimension type of the value
 @return A DEValue boxed to the correct type for this controller
 */
- (DEValue *)valueAfterScrubbingFloat:(DEFloat)floatValue
                 usingEngineDimension:(diamond::engine::Dimension)dimensionValue;

#pragma mark - Text Representation

/**
 This should convert the underlying value into a human readable string

 @param value The current value
 @return A formatted string representation of the value
 */
- (NSString *)stringValueForValue:(DEValue *)value;

/**
 This defines whether the field should show in the grayed out state for when an option is selected rather than an absolute value

 @param value The current value
 @return YES or NO depending on if the value is displaying an autocomplete option
 */
- (BOOL)valueHasAutocompleteOption:(DEValue *)value;

/**
 This is to track the event when the value has been updated for the port
 */
- (void)trackEventUpdateValue:(DEValue *)value forPorts:(NSArray<NSNumber *> *)ports;

@end
