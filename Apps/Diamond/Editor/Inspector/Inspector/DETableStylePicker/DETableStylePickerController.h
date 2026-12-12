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

@class DETableStylePickerController;
@class DETableStylePickerSection;

@protocol DETableStylePickerControllerDelegate

- (nullable NSArray<DETableStylePickerSection *> *)contentForFilter:(NSString *)filter
                                                 inPickerController:(DETableStylePickerController *)pickerController;
- (void)itemPickedWithIdentifier:(NSString *)identifier
              inPickerController:(DETableStylePickerController *)pickerController;

@end

/*
 This class displays rows of items to select, similar to a table view UI. It also has a filter bar at the
 top to filter and select by typing.
 It is best displayed in a Popover.
 */
@interface DETableStylePickerController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, weak) id<DETableStylePickerControllerDelegate> delegate;

- (void)resizeToPreferredSize;

- (void)reloadData;

@end

// This is the padding that cells should use. The left and right padding should use this
// value directly. For the top and bottom each cell should use *half* of this padding so
// that two consecutive cells have the correct padding together.
D_EXTERN const CGFloat DETableStylePickerStandardPadding;

NS_ASSUME_NONNULL_END
