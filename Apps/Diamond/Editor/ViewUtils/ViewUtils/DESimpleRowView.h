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

#import <DEView/DEView.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEOutlineRowView.h>

NS_ASSUME_NONNULL_BEGIN

@class DESimpleRowView;

typedef void (^DESimpleRowViewAction)(DESimpleRowView *);

/**
 A generic table row view that can show a title and an optional RHS action.
 This conforms to the same style that we use throughout the app!
 */
@interface DESimpleRowView : DYView <DEOutlineRowViewSubview>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, strong) DYTextField *titleField;

/**
 Defaults to YES - setting this to NO means the actions will always be visible
 */
@property (nonatomic, assign) BOOL showActionOnHover;

/**
 Set this to display an action on the right hand side of the cell
 */
@property (nonatomic, strong) NSImage *actionIcon;

/**
 When the action is invoked this block will be called. If nil the action will no-op
 */
@property (nonatomic, copy) DESimpleRowViewAction action;

/**
 Calling this will configure the cell for editing and make the title the windows
 first responder. The block should return a string, this is so that the block can do validation
 and modify the string without having to reload data in a table view
 */
- (void)beginEditingTitleWithEndEditingCallback:(NSString * (^)(NSString *value))endEditing;

/**
  Call to force the row view to end editing programmatically.
 */
- (void)endEditing;

@end

NS_ASSUME_NONNULL_END
