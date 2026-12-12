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

/**
 Subclass that provides some extra functionality such as placerholders
 */
@interface DETextView : NSTextView

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, strong) NSAttributedString *de_placeholderString;

@property (nonatomic, copy) void (^onEditingChanged)(DETextView *textView, BOOL isEditing);

/// Using this with textContainerInsets can create asymmetric paddings
@property (nonatomic, assign) CGPoint originOffset;

@end
