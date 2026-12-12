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
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEPortValueViewController.h>
#import <EditorLib/DEResourceManager.h>
#import <Model/DEPatchModel.h>
#import <Model/DEValueFormatter.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEScrollView.h>

@interface DEExtendedPortValueViewController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

@property (nonatomic, strong) DEPortValueViewController *extendedValueViewController;
@property (nonatomic, strong) DEPortValueViewController *originalPortValueViewController;

- (instancetype)initWithPortValueViewController:(DEPortValueViewController *)portValueViewController
                                resourceManager:(DEResourceManager *)resourceManager
                                 valueFormatter:(DEValueFormatter *)valueFormatter
                             currentContainerID:(DEIdentifier)currentContainerID
                                modelController:(DEModelController *)modelController
                                 componentIndex:(NSUInteger)componentIndex
                                        editing:(BOOL)editing
                                          force:(BOOL)force;

- (BOOL)isEditing;
- (void)closeExtendedTextField;

@end
