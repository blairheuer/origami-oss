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

#import <vector>

#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Inspector/DEInspectorAutocompletePopupView.h>
#import <Utils/DDefines.h>

@protocol DEInspectorAutocompletePanelDelegate;

/**
 A custom panel class to present autocomplete options and handle events etc.
 */
@interface DEInspectorAutocompletePanel : NSPanel

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)panelWithAutocompleteOptions:(const std::vector<DEInspectorAutocompleteOption> &)options
                              presentingView:(NSView *)presentingView
                                    delegate:(id<DEInspectorAutocompletePanelDelegate>)delegate;

@property (nonatomic, readonly) NSUInteger selectedIndex;

// Lifecycle
- (void)present;
- (void)dismiss;

// Allows us to select items and handle things like escape and return
- (BOOL)handleCommandWithSelector:(SEL)selector;

// This can be used to present (if required) the autocomplete popover, with the selected option highlighted
- (void)selectAndPresentAutocompleteOptionAtIndex:(NSUInteger)index;
- (void)deselectAllOptions;

@end

/**
 Implement to get information about autocomplete options/status
 */
@protocol DEInspectorAutocompletePanelDelegate <NSObject>
// Selection
- (void)autocompletePanel:(DEInspectorAutocompletePanel *)panel
  didSelectAutocompleteOptionAtIndex:(NSUInteger)index
                        withSelector:(SEL)selector;
// This will be called if the user presses enter while the panel is open but nothing matches
- (void)autocompletePanelWasClosedWithoutSelectedOption:(DEInspectorAutocompletePanel *)panel
                                           withSelector:(SEL)selector;
- (void)autocompletePanelDidTab:(DEInspectorAutocompletePanel *)panel;

// Lifecycle
- (void)autocompletePanelWillAppear:(DEInspectorAutocompletePanel *)panel;
- (void)autocompletePanelDidClose:(DEInspectorAutocompletePanel *)panel;
@end
