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
#import <EditorLib/DEPatchUpgradeCollectionViewItem.h>
#import <EditorLib/DEPatchUpgradeController.h>
#import <EditorLib/DEPatchUpgradeSheetView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEUpgradeReferences;
@protocol DEPatchUpgradeSheetViewControllerDelegate;

typedef NS_ENUM(NSUInteger, DEUpgradeEntrypoint);

@interface DEPatchUpgradeSheetViewController : NSViewController <DEPatchUpgradeSheetViewDelegate,
                                                                 NSCollectionViewDelegate,
                                                                 NSCollectionViewDataSource,
                                                                 DEPatchUpgradeCollectionViewItemDelegate>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DEPatchUpgradeSheetViewControllerDelegate>)delegate
               upgradeController:(DEPatchUpgradeController *)upgradeController
                 modelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

- (void)present:(DECompositionUpgradeViewModel)compositionUpgradeViewModel entrypoint:(DEUpgradeEntrypoint)entrypoint;

@end

@protocol DEPatchUpgradeSheetViewControllerDelegate <NSObject>

- (void)performUpgradesWithUpgradeReferences:(NSSet<DEUpgradeReferences *> *)upgradeReferences
                                   andStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)stylesToUpgrade;

- (NSView *)presentingViewForSheet;

- (void)closeSheet;

@end

NS_ASSUME_NONNULL_END
