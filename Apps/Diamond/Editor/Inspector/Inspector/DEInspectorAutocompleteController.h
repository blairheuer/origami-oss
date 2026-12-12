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

/**
 This allows us to change the style of the field based on context, such as if an option has been selected

 - DEInspectorAutocompleteDisplayStyleEnabled: This is the style when typing, and will usually color the text as black
 - DEInspectorAutocompleteDisplayStyleAutocompleteSelected: This is the style when an option is selected, often gray/dimmed
 */
typedef NS_ENUM(NSUInteger, DEInspectorAutocompleteDisplayStyle) {
  DEInspectorAutocompleteDisplayStyleEnabled,
  DEInspectorAutocompleteDisplayStyleEnabledEditing,
  DEInspectorAutocompleteDisplayStyleAutocompleteSelected,
};

@protocol DEInspectorAutocompleteControllerDelegate;

/**
 Helper object which should be owned by a textfield doing autocomplete. Allows us to reuse logic between components/views
 */
@interface DEInspectorAutocompleteController<__covariant ObjectType> : NSObject

+ (instancetype)controllerWithOwner:(ObjectType)view
                autocompleteOptions:(std::vector<DEInspectorAutocompleteOption>)options
                           delegate:(id<DEInspectorAutocompleteControllerDelegate>)delegate;

@property (nonatomic, readonly, weak) ObjectType view;

#pragma mark - Querying Autocomplete Status

// Both of the following methods do lowercase string search and strip newlines before comparing

// Answers the question of "Does this text match any of the autocomplete options?"
- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithText:(NSString *)text;

// Answers the question of "Do any of the autocomplete options begin with this text?"
- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithTextPrefix:(NSString *)text;

#pragma mark - Text Events

- (void)textChanged:(NSString *)text;
- (void)textDidBecomeFirstResponder;
- (void)textDidResignFirstResponder;
- (BOOL)handleCommandWithSelector:(SEL)selector;

- (void)showAutocompleteOptionsWithText:(NSString *)text;

@end

@protocol DEInspectorAutocompleteControllerDelegate <NSObject>
// Events that will probably need to be forwarded by the owner of this controller
- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
   didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option;

// Internal events
- (void)autocompleteController:(DEInspectorAutocompleteController *)controller shouldUpdateText:(NSString *)text;
- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
             shouldUpdateStyle:(DEInspectorAutocompleteDisplayStyle)style;

- (void)autocompleteControllerShouldEndEditingText:(DEInspectorAutocompleteController *)controller
                                      withSelector:(SEL)selector;
- (void)autocompleteControllerShouldFindNextKeyView:(DEInspectorAutocompleteController *)controller;
@end
