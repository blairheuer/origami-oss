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

#import "DELayerSearchViewController.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEEditorFocus+Mutations.h>

#import "DELayerSearchView.h"

@interface DELayerSearchViewController () <NSTextFieldDelegate, DELayerSearchViewDelegate, DELayerSearchManagerDelegate>

@end

@implementation DELayerSearchViewController {
  DELayerSearchView *_searchView;

  // prevButtonClicked and nextButtonClicked will trigger controlTextDidEndEditing as selection changes.
  // To prevent hiding the focus ring during this, set this to false.
  BOOL _needsToHideFocusRing;
}

- (void)loadView
{
  _searchView = [[DELayerSearchView alloc] initWithDelegate:self];
  _searchView.searchTextField.searchField.delegate = self;
  auto searchViewNode = [DYNode newWithView:_searchView];
  searchViewNode.size = [DYSize Same:DYDimension.Grow];

  self.view = _searchView;
  self.layerSearchManager.delegate = self;
  _needsToHideFocusRing = YES;
}

- (DEEditorSurfaceType)surfaceType
{
  return DEEditorSurfaceTypeLayerList;
}

- (void)_handleSearchQueryChangeWithFilter:(FilterCategory)filter
{
  NSString *query = [_searchView.searchTextField.stringValue
    stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  [self.layerSearchManager searchQueryChanged:query withFilterCategory:filter];
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  // When clicking next/previous buttons the focus changes, and this text field will end editing.
  // To avoid the focus ring from hiding in these situations, check if we are in the process of selecting a new result layer.
  if (_needsToHideFocusRing && self.layerSearchManager.isSearching) {
    [_searchView.searchTextField hideFocusRing];
  }
}

- (void)controlTextDidChange:(NSNotification *)notification
{
  const BOOL filterIsEmpty = [_searchView.searchTextField categoryStringFilterIsEmpty];
  const BOOL searchStringIsEmpty = [_searchView.searchTextField.stringValue isEqualToString:@""];
  if (filterIsEmpty && searchStringIsEmpty) {
    [self _cancelSearchButKeepActive:YES];
  } else {
    _needsToHideFocusRing = NO;
    [self _handleSearchQueryChangeWithFilter:self.layerSearchManager.currentFilterCategory];
    _needsToHideFocusRing = YES;
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(cancelOperation:)) {
    [self _cancelSearchButKeepActive:NO];
    return YES;
  }
  if (commandSelector == @selector(deleteBackward:)) {
    if (self.layerSearchManager.currentFilterCategory != NoneFilterCategory) {
      if (_searchView.searchTextField.stringValue.length >= 1) {
        // only a single letter in the textView,
        return NO;
      }
      [self _cancelSearchButKeepActive:YES];
      return YES;
    }
  }
  if (commandSelector == @selector(insertNewline:)) {
    NSEvent *event = NSApp.currentEvent;
    if ((event.modifierFlags & NSEventModifierFlagShift) == NSEventModifierFlagShift) {
      _needsToHideFocusRing = NO;
      [self prevButtonClicked];
      _needsToHideFocusRing = YES;
      return YES;
    }
    _needsToHideFocusRing = NO;
    [self nextButtonClicked];
    _needsToHideFocusRing = YES;
    return YES;
  }
  return NO;
}

#pragma mark - DELayerSearchViewDelegate

- (void)filterCategoryChanged:(FilterCategory)filter
{
  [self _handleSearchQueryChangeWithFilter:filter];
}

- (void)nextButtonClicked
{
  _needsToHideFocusRing = NO;
  [self.layerSearchManager nextButtonClicked];
  _needsToHideFocusRing = YES;
}

- (void)prevButtonClicked
{
  _needsToHideFocusRing = NO;
  [self.layerSearchManager prevButtonClicked];
  _needsToHideFocusRing = YES;
}

- (void)cancelButtonClicked
{
  [self _cancelSearchButKeepActive:YES];
}

#pragma mark - DELayerSearchManagerDelegate

- (void)updateSearchViewHintWithCurrentIndex:(NSInteger)currentIndex outOf:(NSInteger)totalResults
{
  // hide the hint view if we have selected a non-result
  if (currentIndex == 0 && totalResults > 0) {
    _searchView.searchTextField.resultHintText = @"";
  } else {
    _searchView.searchTextField.resultHintText =
      [NSString stringWithFormat:@"%ld of %ld", (long)currentIndex, (long)totalResults];
  }
}

#pragma mark - Focus observer

- (void)focusDidChange:(DEEditorFocus *)focus from:(DEEditorFocus *)oldValue
{
  // if no longer searching but field is active, hide search
  if (!self.layerSearchManager.isSearching && _searchView.isActive) {
    [self _cancelSearchButKeepActive:NO];
  }
}

#pragma mark -Helpers

- (void)_cancelSearchButKeepActive:(BOOL)shouldStayActive
{
  // We need to clear text, filter, and result hint no matter if we are keeping the view active or not.
  _searchView.isActive = NO;

  [self _handleSearchQueryChangeWithFilter:NoneFilterCategory];

  if (!self.layerSearchManager.isSearching && self.layerSearchManager.wasSearching) {
    [self.layerSearchManager selectLastIndex];
  }

  if (shouldStayActive) {
    _searchView.isActive = shouldStayActive;
  }
}

@end
