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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DEUpgradeReferences.h>

@class DEComposition;
@class DEPatchLibrary;

@interface DEInsertionModel (UpgradePatches)

/**
 * The essence of patch upgrading is to take any patch that is active in the user's composition and replace its subgraph with the latest version, upgrading any ports as necessary.
 * However, we will stop upgrading if we see a patch with no prototype, since we consider this to be a user-defined macro patch that isn't versioned.
 * When comparing two prototypes to decide if the passed in patch is an upgrade use the following logic:
 *   - If the library patch has a editorData.prototypeVersion that is greater or equal to the one in the composition, replace it
 * To upgrade a patch:
 *   - compare the ports with tags. The tagged ports in the old patch are replaced by the tagged ports in the new patch.
 *   - Ports without tags are transferred to the new patch verbatim this supports (Multiplexer / Index Switch)
 */
+ (DEForcedMigrationResult)upgradeBuiltinsInComposition:(DEForcedMigrationResult)forcedMigrationResult
                                           patchLibrary:(DEPatchLibrary *)patchLibrary
                                       staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues;

+ (nullable instancetype)upgradeComposition:(DEComposition *)composition
                               patchLibrary:(DEPatchLibrary *)patchLibrary
                           staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
                             upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
                      onlyUpgradeReferences:(nullable NSSet<DEUpgradeReferences *> *)onlyUpgradeReferences
                       outUpgradeReferences:(NSSet<DEUpgradeReferences *> **)outUpgradeReferences;

+ (nullable DEInsertionModel *)upgradeContainer:(DEPatchContainer *)container
                               staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
                                   patchLibrary:(DEPatchLibrary *)library
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
                           outUpgradeReferences:(NSMutableSet<DEUpgradeReferences *> *)outUpgradeReferences;

@end
