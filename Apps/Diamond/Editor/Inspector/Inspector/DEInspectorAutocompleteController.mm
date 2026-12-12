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

#import "DEInspectorAutocompleteController.h"

#import "DEInspectorAutocompletePanel.h"

@interface DEInspectorAutocompleteController () <DEInspectorAutocompletePanelDelegate>

@property (nonatomic, strong) DEInspectorAutocompletePanel *autocompletePanel;

@end

@implementation DEInspectorAutocompleteController {
  NSView *_owner;
  std::vector<DEInspectorAutocompleteOption> _autocompleteOptions;
  __weak id<DEInspectorAutocompleteControllerDelegate> _delegate;
}

+ (instancetype)controllerWithOwner:(id)view
                autocompleteOptions:(std::vector<DEInspectorAutocompleteOption>)options
                           delegate:(id<DEInspectorAutocompleteControllerDelegate>)delegate
{
  DEInspectorAutocompleteController *controller = [[self alloc] init];
  if (!controller) {
    return nil;
  }

  controller->_owner = view;
  controller->_delegate = delegate;
  controller->_autocompleteOptions = options;

  // Reset to our default style
  [controller->_delegate autocompleteController:controller
                              shouldUpdateStyle:DEInspectorAutocompleteDisplayStyleEnabled];

  return controller;
}

- (id)view
{
  return _owner;
}

- (DEInspectorAutocompletePanel *)autocompletePanel
{
  if (_autocompletePanel == nil) {
    _autocompletePanel = [DEInspectorAutocompletePanel panelWithAutocompleteOptions:self->_autocompleteOptions
                                                                     presentingView:self.view
                                                                           delegate:self];
  }
  return _autocompletePanel;
}

#pragma mark - Querying Autocomplete Status

- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithTextPrefix:(NSString *)text
{
  const NSUInteger index = [self _firstOptionIndexBeginningWithText:text];
  if (index == NSNotFound) {
    return std::nullopt;
  }
  return _autocompleteOptions[index];
}

- (std::optional<DEInspectorAutocompleteOption>)bestMatchingAutocompleteOptionWithText:(NSString *)text
{
  const NSUInteger index = [self _firstOptionIndexMatchingText:text];
  if (index == NSNotFound) {
    return std::nullopt;
  }
  return _autocompleteOptions[index];
}

- (void)showAutocompleteOptionsWithText:(NSString *)text
{
  if (self.autocompletePanel.visible || _autocompleteOptions.empty()) {
    return;
  }

  NSUInteger matchedIndex = [self _firstOptionIndexBeginningWithText:text];
  [self presentAutocompleteOptionWithText:text andMaybeSelectAtIndex:matchedIndex];
}

- (void)presentAutocompleteOptionWithText:(NSString *)text andMaybeSelectAtIndex:(NSUInteger)index
{
  NSUInteger resultIndex = index;
  if (index != NSNotFound) {
    DEInspectorAutocompleteOption option = _autocompleteOptions[index];
    if (option.autoSelectRequiresExactMatch && ![[text lowercaseString] isEqualToString:option.title]) {
      // Don't auto select, because option requires exact match (e.g. 100%)
      resultIndex = NSNotFound;
    }
  }

  [self.autocompletePanel selectAndPresentAutocompleteOptionAtIndex:resultIndex];
}

#pragma mark - Text Events

- (void)textChanged:(NSString *)text
{
  NSUInteger oldIndex = self.autocompletePanel.selectedIndex;
  if (text.length == 0 && !_autocompleteOptions.empty()) {
    // Show the autocomplete menu (and reset which option we have selected)
    [self presentAutocompleteOptionWithText:text andMaybeSelectAtIndex:NSNotFound];
  }

  // See if our text matches an autocomplete option. If it DOES we should show the popover and highlight the correct option
  NSUInteger matchedIndex = [self _firstOptionIndexBeginningWithText:text];

  if (matchedIndex != NSNotFound) {
    // If we've just matched something we should show it
    [self presentAutocompleteOptionWithText:text andMaybeSelectAtIndex:matchedIndex];
  } else if (self.autocompletePanel.visible && matchedIndex == NSNotFound) {
    // If our popup WAS open and we don't match anything anymore we should deselect options so that enter will not select the option
    [self.autocompletePanel deselectAllOptions];
  }

  if (oldIndex != NSNotFound || matchedIndex == NSNotFound) {
    // Reset our style back to default as we are typing text without a matched option
    [_delegate autocompleteController:self shouldUpdateStyle:DEInspectorAutocompleteDisplayStyleEnabledEditing];
  }
}

- (void)textDidBecomeFirstResponder
{
  [_delegate autocompleteController:self shouldUpdateStyle:DEInspectorAutocompleteDisplayStyleEnabledEditing];
}

- (void)textDidResignFirstResponder
{
  [self.autocompletePanel dismiss];
  [_delegate autocompleteController:self shouldUpdateStyle:DEInspectorAutocompleteDisplayStyleEnabled];
}

- (BOOL)handleCommandWithSelector:(SEL)selector
{
  return [self.autocompletePanel handleCommandWithSelector:selector];
}

#pragma mark - Helpers

- (NSUInteger)_firstOptionIndexBeginningWithText:(NSString *)text
{
  if (text.length == 0) {
    return NSNotFound;
  }

  // Make sure our text is lowercase and and doesn't contain new lines
  text = [[text lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
  NSUInteger index = 0;
  for (const auto &option : _autocompleteOptions) {
    if ([[option.title lowercaseString] hasPrefix:text]) {
      return index;
    }
    index++;
  }
  return NSNotFound;
}

- (NSUInteger)_firstOptionIndexMatchingText:(NSString *)text
{
  if (text.length == 0) {
    return NSNotFound;
  }

  // Make sure our text is lowercase and and doesn't contain new lines
  text = [[text lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
  NSUInteger index = 0;
  for (const auto &option : _autocompleteOptions) {
    if ([[option.title lowercaseString] isEqualToString:text]) {
      return index;
    }
    index++;
  }
  return NSNotFound;
}

#pragma mark - DEInspectorAutocompletePanelDelegate

- (void)autocompletePanel:(DEInspectorAutocompletePanel *)panel
  didSelectAutocompleteOptionAtIndex:(NSUInteger)index
                        withSelector:(SEL)selector
{
  if (index != NSNotFound) {
    const auto &option = _autocompleteOptions[index];
    [_delegate autocompleteController:self shouldUpdateText:option.title];
    [_delegate autocompleteController:self shouldUpdateStyle:DEInspectorAutocompleteDisplayStyleAutocompleteSelected];
    [_delegate autocompleteController:self didSelectAutocompleteOption:option];
  }

  // Stop editing when enter/tab is pressed, regardless of if an option was selected or not
  [self.autocompletePanel dismiss];
  [_delegate autocompleteControllerShouldEndEditingText:self withSelector:selector];
}

- (void)autocompletePanelWasClosedWithoutSelectedOption:(DEInspectorAutocompletePanel *)panel withSelector:(SEL)selector
{
  [self.autocompletePanel dismiss];
  [_delegate autocompleteControllerShouldEndEditingText:self withSelector:selector];
}

- (void)autocompletePanelWillAppear:(DEInspectorAutocompletePanel *)panel
{
}

- (void)autocompletePanelDidClose:(DEInspectorAutocompletePanel *)panel
{
}

- (void)autocompletePanelDidTab:(DEInspectorAutocompletePanel *)panel
{
  [_delegate autocompleteControllerShouldFindNextKeyView:self];
}

@end
