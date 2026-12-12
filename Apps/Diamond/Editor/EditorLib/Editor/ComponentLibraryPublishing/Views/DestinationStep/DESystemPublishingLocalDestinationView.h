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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract View for selecting local export destination
 *
 * @discussion Displays a checkbox for toggling the "Publish Locally"
 * option in the third step of the Component Publishing Wizard, and a button for selecting
 * where the Library will be published on the user's computer.
 * When the checkbox is toggled to YES, the button will be automatically unhidden which lets users select
 * where they want to export the Component Library to.
 * When the checkbox is toggled to NO, the button will be automatiically hidden.
 * By default, the button is hidden.
 * See design spec:
 * https://www.figma.com/file/ul0AGi0u8sNPjdvlp8wsvu/Component-Store?node-id=4097%3A57033&t=NXWN3eqOGfd6bJZt-0
 *
 * Use the @c onCheckboxChange to listen to changes to the checkbox state
 * Use the @c onDestinationButtonPressed to listen for when the destination button is pressed
 */
@interface DESystemPublishingLocalDestinationView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)
  initWithDestinationURLString:(NSString *)destinationURLString
              onCheckboxChange:(void (^)(DESystemPublishingLocalDestinationView *view, BOOL isChecked))onCheckboxChange
    onDestinationButtonPressed:(void (^)(DESystemPublishingLocalDestinationView *))onDestinationButtonPressed
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

/**
 * @abstract Manually toggle the checkbox
 *
 * @discussion Manually toggling this will tell yoga that it needs to update
 * to account for hidden/unhidden state of the destination button.
 * The completion blocks from the initializer are not called, when this is manually called.
 */
- (void)setPublishLocallyIsChecked:(BOOL)isChecked;

- (BOOL)publishLocallyIsChecked;

/**
 * @abstract Manually set the title of the destination button
 *
 * @discussion Manually setting this will tell yoga that it needs to update
 * to account for the width of the button
 * The completion blocks from the initializer are not called, when this is manually called.
 */
- (void)setDestinationURLString:(NSString *)urlString;

- (void)toggleDestinationButtonIsHidden:(BOOL)isHidden;

@end

NS_ASSUME_NONNULL_END
