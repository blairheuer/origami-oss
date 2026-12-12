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

#import "FBColorPicker.h"

#import "FBColorChooserViewController.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *const kColorKitAnalyticsId = @"ColorKit";

@interface FBColorPicker ()

@property (nonatomic, readwrite, strong) FBColorChooserViewController *colorViewController;

@end

@implementation FBColorPicker {
  NSArray<NSString *> *_tabTitles;
}

- (id)init
{
  return [self initWithTabs:nil];
}

- (instancetype)initWithTabs:(nullable NSArray<NSString *> *)tabTitles
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _tabTitles = [tabTitles copy];
  return self;
}

- (FBColorChooserViewController *)colorViewController
{
  if (!_colorViewController) {
    // Lazily instantiate our view controller
    _colorViewController = [[FBColorChooserViewController alloc] initWithTabs:_tabTitles tabDelegate:self];
    _colorViewController.isSketch = NO;
    _colorViewController.colorPicker = self;
  }
  return _colorViewController;
}

- (void)onTabChanged:(NSNumber *)tabSelectedIndex
{
  if ([_delegate respondsToSelector:@selector(colorPicker:selectedTabAtIndex:)]) {
    [_delegate colorPicker:self selectedTabAtIndex:tabSelectedIndex];
  }
}

- (NSView *)colorPickerView
{
  return self.colorViewController.view;
}

- (void)colorPicker:(nullable FBColorPicker *)chooserView
      choseNewColor:(NSColor *)newColor
         identifier:(NSString *)identifier
               name:(NSString *)name
{
  if (self.delegate) {
    [self.delegate colorPicker:self choseNewColor:newColor];
  }

  [NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (void)setColor:(NSColor *)color
{
  [_colorViewController setColor:color];
}

#pragma mark - Document Colors

- (void)setDocumentColors:(NSArray<NSDictionary *> *)colors
{
  [self.colorViewController setDocumentColors:colors];
}

- (void)onSaveDocumentColor:(NSColor *)color
{
  if ([_delegate respondsToSelector:@selector(colorPicker:didSaveDocumentColor:)]) {
    [_delegate colorPicker:self didSaveDocumentColor:color];
  }
  [self refreshDocumentColors];
}

- (void)onDeleteDocumentColorAtIndex:(NSUInteger)index
{
  if ([_delegate respondsToSelector:@selector(colorPicker:didDeleteDocumentColorAtIndex:)]) {
    [_delegate colorPicker:self didDeleteDocumentColorAtIndex:index];
  }
  [self refreshDocumentColors];
}

- (void)refreshDocumentColors
{
  if ([_delegate respondsToSelector:@selector(documentColorsForColorPicker:)]) {
    NSArray<NSDictionary *> *colors = [_delegate documentColorsForColorPicker:self];
    [self setDocumentColors:colors];
  }
}

- (void)setDocumentColorsEnabled:(BOOL)enabled
{
  [self.colorViewController setDocumentColorsEnabled:enabled];
}

@end

NS_ASSUME_NONNULL_END
