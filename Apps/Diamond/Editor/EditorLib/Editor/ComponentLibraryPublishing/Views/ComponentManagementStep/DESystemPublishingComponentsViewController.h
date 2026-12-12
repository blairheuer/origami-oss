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
#import <EditorLib/DESystemPublishingStepViewController.h>

NS_ASSUME_NONNULL_BEGIN

@class DEModelController;

@interface DESystemPublishingComponentsViewController : DESystemPublishingStepViewController

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate
                 modelController:(DEModelController *)modelController
                     isNewSystem:(BOOL)isNewSystem NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
