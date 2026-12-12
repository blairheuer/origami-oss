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

#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

@class DEResourceManager;
@class DEStyleLibrary;
@class DETypeInfo;
@class DEValue;
@class DEValueFormatter;
@protocol DEExternalMediaCoordinator;

NS_ASSUME_NONNULL_BEGIN

/**
 Special view to 'host' an inspector field and listen to events.
 If the value is nil, then this will force an empty field to be shown
 */
@interface DEInspectorFieldHostView : DYView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

/**
 Creates a new inspector host view by mounting a row controller based on the type passed in

 @param typeInfo The type to display
 @param value The value to display
 @param valueFormatter An instance of a value formatter for things like number formatting
 @param resourceManager An instance of the resource manager for picking media
 @param mediaCoordinator An object to delegate to for picking media from an inspector field, can be nil if you don't need to support this
 @param styleLibrary An instance of the style library
 @param onChange A block to be called when the value changes. This block can return a new value that will be set on the field.
                 This allows for doing things like min/max constraints when the value changes

 @return A new inspector host view ready for some inspecting!
 */
- (instancetype)initWithTypeInfo:(DETypeInfo *)typeInfo
                           value:(nullable DEValue *)value
                  valueFormatter:(nullable DEValueFormatter *)valueFormatter
                 resourceManager:(nullable DEResourceManager *)resourceManager
                mediaCoordinator:(nullable id<DEExternalMediaCoordinator>)mediaCoordinator
                    styleLibrary:(nullable DEStyleLibrary *)styleLibrary
                        onChange:(DEValue * (^)(DEValue *_Nullable value))onChange NS_DESIGNATED_INITIALIZER;

/// Call if you need to manually set the value again without rebuilding.
- (void)setValue:(nullable DEValue *)value;

@end

NS_ASSUME_NONNULL_END
