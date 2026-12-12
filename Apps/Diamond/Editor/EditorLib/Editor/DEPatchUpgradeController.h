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
#import <EditorLib/DEModelController.h>
#import <Model/DEUpgradeReferences.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEInsertionModel;
@class DEPatchContainer;
@class DEStyledSystemInfo;

@protocol DEPatchUpgradeControllerDelegate;

struct DECompositionUpgradeViewModel {
  DEInsertionModel *upgradedGraph;
  NSDictionary<NSString *, DEStyledSystemInfo *> *stylesToUpgrade;
  NSSet<DEUpgradeReferences *> *upgradeReferences;
};

/**
 Handles upgrading patches, including optionally showing a dialog to the user before making changes
 */
D_FINAL_CLASS
@interface DEPatchUpgradeController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(nullable id<DEPatchUpgradeControllerDelegate>)delegate
                 modelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

- (BOOL)compositionHasUpgrades;

- (DECompositionUpgradeViewModel)compositionUpgradeViewModel;

- (void)forceUpgradesInContainer:(DEPatchContainer *)container;

- (BOOL)prototypeUpdatesAvailable:(NSString *)prototype;

@end

@protocol DEPatchUpgradeControllerDelegate <NSObject>

- (void)patchUpgradeController:(DEPatchUpgradeController *)controller
               upgradedToModel:(DEInsertionModel *)upgradedModel
                upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)upgradedStyles;

@end

NS_ASSUME_NONNULL_END
