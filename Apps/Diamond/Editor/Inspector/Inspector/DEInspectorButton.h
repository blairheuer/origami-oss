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

@interface DEInspectorButton : DEButton <DESizable, DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSColor *titleColor;
@property (nonatomic, assign) BOOL centerAlignTitle;
@property (nonatomic, copy) NSFont *font;

/**
 When this is set the button will show "Multiple". This can be used if the button is representing
 multiple values that aren't equal
 */
@property (nonatomic, assign) BOOL mixed;

@property (nonatomic, assign) NSEdgeInsets titlePadding;

- (NSColor *)borderColorForState:(DEControlState)state;
- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)backgroundColorForState:(DEControlState)state;
- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state;

@end
