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

NS_ASSUME_NONNULL_BEGIN

/**
 Text field with a large font, and no border. This control shows selection state
 with a bottom border that changes color when the control is first responder
 This control has an edit icon on the right that shows up on hover.
 */
@interface DEFormEditableTitleField : NSTextField

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, copy) void (^finishedEditing)(NSString *value);

/// When set to YES this text field would not allow finalizing the edit if the content/string is empty
/// and instead it would be reverted to the previous value.
/// By default this property is set to NO.
@property (nonatomic, assign) BOOL rejectEmptyValues;

@end

NS_ASSUME_NONNULL_END
