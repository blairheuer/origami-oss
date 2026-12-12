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

#import <AppKit/AppKit.h>
#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEButton.h>
#import <ViewUtils/DESizable.h>

/**
 This is similar to DEInspectorColorWell, but it specifically is for a list of color styles
 and not for choosing any 'ol color that you want. It displays a down arrow to indicate that
 there is a list of colors to pick from.
 It pairs well with a DEInspectorLabel to show the name of the picked color style and
 DETableStylePickerController to show a list of possible colors. This only handles the
 display of the color and getting a click event.
 */
@interface DEInspectorColorStyleWell : DEButton <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) BOOL mixed;

@property (nonatomic, copy) NSColor *color;

@property (nonatomic, copy) NSColor *borderColor;

@end
