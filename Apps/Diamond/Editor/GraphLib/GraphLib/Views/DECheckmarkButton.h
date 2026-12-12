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

#ifndef DE_DECheckmarkButton_h
#define DE_DECheckmarkButton_h

#import <AppKit/AppKit.h>
#import <EditorLib/DEPortValueComponentStylingAttributes.h>
#import <Utils/DDefines.h>

@interface DECheckmarkButton : NSControl

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nullable, copy) NSFont *font;

@property (nonatomic, assign) DEPortValueComponentStylingAttributes style;

@property (nonatomic, assign) BOOL checked;

@property (nonatomic, assign) BOOL hovered;

+ (CGSize)defaultSize;

@end
#endif // DE_DECheckmarkButton_h
