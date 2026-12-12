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
#import <DYDesktop/DYContainerView.h>
#import <DYLayout/DYViewProtocol.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Detail view check box
 *
 * @discussion A view that contains a check box to the left
 * with a title label and subtitle label in vertical order.
 * It is meant to be reused for the third step of the Component Publishing Wizard.
 */
@interface DESystemPublishingCheckboxDetailsView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTitle:(NSString *)title
                      subtitle:(NSString *)subtitle
              onCheckboxChange:(void (^)(BOOL isChecked))onCheckboxChange
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

/**
 * @abstract Manually toggles the checkbox
 *
 * @discussion Manually sets the state of the checkbox
 * but does not call the @c onCheckboxChange block.
 * This is for setting state
 */
- (void)toggleCheckbox:(BOOL)isChecked;

- (BOOL)checkBoxIsChecked;

@end

NS_ASSUME_NONNULL_END
