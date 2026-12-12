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

#import "DEInspectorAutocompleteTextField.h"

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorAutocompleteController.h"
#import "DEInspectorTextField+Subclass.h"

typedef void (^DEInspectorAutocompleteAction)(void);

@interface DEInspectorAutocompleteTextField () <DEInspectorAutocompleteControllerDelegate>
@end

@implementation DEInspectorAutocompleteTextField {
  DEInspectorAutocompleteController<DEInspectorAutocompleteTextField *> *_autocompleteController;
}

#pragma mark - Autocompletion

- (void)setAutoCompleteOptions:(std::vector<DEInspectorAutocompleteOption>)autoCompleteOptions
{
  DSetterReturnIfSameValue(_autoCompleteOptions, autoCompleteOptions);
  _autoCompleteOptions = autoCompleteOptions;

  // Create a new controller with updated options
  _autocompleteController = [DEInspectorAutocompleteController controllerWithOwner:self
                                                               autocompleteOptions:autoCompleteOptions
                                                                          delegate:self];

  if (!_autoCompleteOptions.empty()) {
    auto __weak weakSelf = self;
    [self onArrowsClick:^(DEInspectorTextField *_Nonnull) {
      // Show the autocomplete
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      // Show the autocomplete panel and select the best matching item
      [strongSelf->_autocompleteController showAutocompleteOptionsWithText:strongSelf.value];
    }];
  } else {
    [self onArrowsClick:^(DEInspectorTextField *_Nonnull) {
    }];
  }
}

- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithTextPrefix:(NSString *)text
{
  return [_autocompleteController bestMatchingAutocompleteOptionWithTextPrefix:text];
}

- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithText:(NSString *)text
{
  return [_autocompleteController bestMatchingAutocompleteOptionWithText:text];
}

#pragma mark - TextField Events

- (void)textDidChange:(NSTextField *)textField
{
  [_autocompleteController textChanged:textField.stringValue];
}

- (void)textFieldDidBecomeFirstResponder:(NSTextField *)field
{
  if (!_autoCompleteOptions.empty()) {
    // Show the arrows view and hide any units
    self.showArrows = YES;
  }
  [_autocompleteController textDidBecomeFirstResponder];
}

- (void)textFieldDidResignFirstResponder:(NSTextField *)field
{
  self.showArrows = NO;
  [_autocompleteController textDidResignFirstResponder];
}

- (BOOL)handleCommandWithSelector:(SEL)selector
{
  return [_autocompleteController handleCommandWithSelector:selector];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {30, INFINITY}, .height = 22};
}

#pragma mark - DEInspectorAutocompleteControllerDelegate

- (void)autocompleteControllerShouldEndEditingText:(DEInspectorAutocompleteController *)controller
                                      withSelector:(SEL)selector
{
  // We can just no-op for this one as the text gets selected when enter is pressed
}

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
   didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option
{
  [[self de_sendAction] autocompleteField:self didSelectAutocompleteOption:option];
}

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
             shouldUpdateStyle:(DEInspectorAutocompleteDisplayStyle)style
{
  // no-op here as this is handled by our row controller in the inspector
}

- (void)autocompleteControllerShouldFindNextKeyView:(DEInspectorAutocompleteController *)controller
{
  NSView *const currentKeyView = [self viewForKeyViewLoop];
  NSView *nextKeyView = [currentKeyView nextKeyView];

  while (nextKeyView && nextKeyView != currentKeyView) {
    if ([nextKeyView canBecomeKeyView]) {
      [self.window makeFirstResponder:nextKeyView];
      return;
    }
    nextKeyView = [nextKeyView nextKeyView];
  }
}

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller shouldUpdateText:(NSString *)text
{
  self.underlyingTextField.stringValue = text;
}

@end
