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

#import <DEView/DEView.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

/**
 View to show an array of dropdown options, which can be cycled through with the methods below.
 This view shouldn't become first responder and should be shown from other controls, which will handle when options are cycled
 */
@interface DEInspectorAutocompletePopupView : DEView <DESizable>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame
                      options:(const std::vector<DEInspectorAutocompleteOption> &)options NS_DESIGNATED_INITIALIZER;

- (void)selectNextItem;
- (void)selectPreviousItem;
- (void)selectItemAtIndex:(NSUInteger)index;

/**
 Can be used to query the current item at a certain point, e.g. for mouse events

 @param position The position to check
 @return An index or NSNotFound if nothing was hit at the passed position
 */
- (NSUInteger)indexOfItemAtPosition:(CGPoint)position;

/**
 Get the currently selected index, can be NSNotFound
 */
@property (nonatomic, readonly, assign) NSUInteger selectedIndex;

@end
