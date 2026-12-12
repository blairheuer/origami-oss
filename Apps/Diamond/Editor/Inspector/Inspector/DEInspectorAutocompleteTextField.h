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

#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Inspector/DEInspectorTextField.h>

/**
 A combobox style control that can present autocomplete options
 */
@interface DEInspectorAutocompleteTextField : DEInspectorTextField

@property (nonatomic, assign) std::vector<DEInspectorAutocompleteOption> autoCompleteOptions;

// Both of the following methods do lowercase string search and strip newlines before comparing

// Answers the question of "Does this text match any of the autocomplete options?"
- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithText:(NSString *)text;

// Answers the question of "Do any of the autocomplete options begin with this text?"
- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithTextPrefix:(NSString *)text;

@end

@protocol DEInspectorAutocompleteTextFieldResponder <NSObject>
- (void)autocompleteField:(DEInspectorAutocompleteTextField *)field
  didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option;

@end
