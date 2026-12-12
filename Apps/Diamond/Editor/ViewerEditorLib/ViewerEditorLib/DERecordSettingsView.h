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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

#import "DERecordSourceConfig.h"

@class DEDeviceInfo;
@class DEPixelcloudUploadWarning;
@protocol DERecordSettingsViewDelegate;

@interface DERecordSettingsView : NSVisualEffectView

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readwrite, weak) id<DERecordSettingsViewDelegate> delegate;

- (instancetype)initWithDevice:(DEDeviceInfo *)device
                  sourceConfig:(const DERecordSourceConfig &)sourceConfig NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

/// Shown above the settings when set; nil hides it.
@property (nonatomic, strong) DEPixelcloudUploadWarning *uploadWarning;

- (CGSize)preferredContentSize;

@end

@protocol DERecordSettingsViewDelegate

- (void)recordSettingsView:(DERecordSettingsView *)view updatedSourceConfig:(const DERecordSourceConfig &)sourceConfig;
- (void)recordSettingsViewShouldCancel:(DERecordSettingsView *)view;
- (void)recordSettingsViewShouldRecord:(DERecordSettingsView *)view;
- (void)recordSettingsViewSizeUpdate:(DERecordSettingsView *)view;

@end
