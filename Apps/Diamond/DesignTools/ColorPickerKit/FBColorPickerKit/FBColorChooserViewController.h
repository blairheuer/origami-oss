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

#import <WebKit/WebFrameLoadDelegate.h>
#import <WebKit/WebUIDelegate.h>

#import <Cocoa/Cocoa.h>
#import <FBColorPickerKit/FBColorPicker.h>

NS_ASSUME_NONNULL_BEGIN

@interface FBColorChooserViewController : NSViewController

@property (nullable, nonatomic, weak) FBColorPicker *colorPicker;
@property (nullable, nonatomic, copy) NSString *selectedOrganization;
@property (nonatomic, assign) BOOL isSketch;

- (instancetype)initWithTabs:(nullable NSArray<NSString *> *)tabTitles tabDelegate:(nullable id)delegate;

- (void)setColor:(NSColor *)color;

- (void)saveOrganizationPreference:(NSString *)orgUUID;

- (void)saveColorGroupOrTheme:(NSString *)colorSystem;

- (void)saveColorMode:(NSString *)colorMode;

#pragma mark - Document Colors

/// Updates the document colors displayed in the ColorKit dropdown.
- (void)setDocumentColors:(NSArray<NSDictionary<NSString *, id> *> *)colors;

/// Enables or disables the Document colors feature in the ColorKit dropdown (based on DEPreferences gating).
- (void)setDocumentColorsEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
