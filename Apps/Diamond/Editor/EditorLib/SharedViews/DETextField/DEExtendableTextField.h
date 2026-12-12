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
#import <EditorLib/DETextField.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEExtendableTextFieldCell : DETextFieldCell

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, getter=isExtended, assign) BOOL extended;
@property (nonatomic, assign) BOOL centersVertically;
@end

@interface DEExtendableTextField : DETextField

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, strong) NSColor *textTruncationFadeoutColor;
@property (nonatomic, strong) NSColor *textTruncationShadowColor;

@property (nonatomic, assign) BOOL useShadowTruncation;

@property (nonatomic, getter=isExtended, assign) BOOL extended;

@property (nonatomic, assign) BOOL centersVertically;

- (BOOL)startEditing;
- (void)stopEditing;

@end

NS_ASSUME_NONNULL_END
