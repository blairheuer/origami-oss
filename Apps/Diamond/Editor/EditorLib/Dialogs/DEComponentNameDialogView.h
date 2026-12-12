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
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEEditorFocus+Selection.h>
#import <Utils/DDefines.h>

@protocol DEComponentNameDialogViewDelegate;

@interface DEComponentNameDialogView : DYContainerView <DYAutoSizableView>
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DEComponentNameDialogViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE
- (void)refreshConfirmButton;

- (void)setNameTextField:(NSString *)string;
- (void)setTitleField:(NSString *)string;
- (void)setDescriptionField:(NSString *)string;
- (void)setButtonTitle:(NSString *)string;

@property (nonatomic, strong) DYTextField *nameField;
@end

@protocol DEComponentNameDialogViewDelegate <NSObject>
- (void)cancelledCreation;
- (void)addedComponent:(NSString *)name;
- (void)clickedHelpButton;
- (BOOL)isNameValid:(NSString *)nameToValidate;
@end
