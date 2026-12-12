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

#import <Foundation/Foundation.h>

#import <Model/DEConnectionModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValueType.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/builtins_generated.h>

// Some patches change prototype during upgrade - this function will tell you what to map to
D_EXTERN NSString *prototypeForPatchUpgrade(NSString *prototype, const DEIdentifier builtin, const BOOL isLayer);

// Checks if the passed in patch and potential upgrade are equal or whether they differ and patch requires an upgrade
D_EXTERN BOOL needsUpgradeWithPatch(DEPatchInstance *patch, DEPatchInstance *patchToUpgradeTo);

#pragma mark - Helpers to provide special case patches for upgrade

// Helper method to copy info from ports from one patch to another. This copies editor data and name
D_EXTERN DEPatchInstance *copyPortInfo(DEPatchInstance *to, DEPatchInstance *from);

/// Returns a best-guess mapping from input and outputs id from old to their counterparts in newer
D_EXTERN DEIdentifierMap DEBestGuessPortMappingBetween(id<DEPatchMain> old, id<DEPatchMain> newer);

D_EXTERN NSDictionary<NSNumber *, NSNumber *> *findChangedPortIdentifiersAfterUpgrade(NSArray<DEPortModel *> *oldPorts,
                                                                                      NSArray<DEPortModel *> *newPorts);

#pragma mark - Upgrade Categories

@interface DEPortModel (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPortModel *)model;
- (BOOL)isKindOfEqual:(DEPortModel *)other;
@end

@interface DEPatchEditorData (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPatchEditorData *)model;
@end

@interface DEPortEditorData (UpgradeUtils)
- (BOOL)isPrototypicallyEqual:(DEPortEditorData *)model;
@end

@interface DEExternalComponent (UpgradeUtils)
- (BOOL)isKindOfEqual:(DEExternalComponent *)other;
@end

@interface DEComponentAndValues (UpgradeUtils)
/// Checks everything but the resources only at the identifier level.
- (BOOL)isKindOfEqual:(DEComponentAndValues *)other;
@end

@interface DEPatchContainer (UpgradeUtils)
/*
 This upgrades existing patch into newPatch (by calling updateToMatchPrototype:), and then
 also replaces existing by newPatch in our own subpatches.
 */
- (DEPatchContainer *)upgradeSubpatch:(DEPatchInstance *)existing
                     withPatchUpgrade:(DEPatchInstance *)newPatch
      upgradedWithExistingIdentifiers:(DEPatchInstance **)outUpgradedPatch;

@end

@interface DEPatchInstance (UpgradeUtils)
// TODO: Don't ignore the layer hierarchy, we should compare somehow with the remapped IDs
- (BOOL)isPrototypicallyEqualIgnoringLayerHierarchy:(DEPatchInstance *)other;

- (DEPatchInstance *)upgradeScriptPatchWithNewPrototype:(DEPatchInstance *)libraryPatch;
/*
 This makes the current instance match the prototype. The internals of this patch will be replaced by the internals
 of libraryPatch (such as the supatches, connections, and layer hierarchy).
 Our identifier will not change, and we try to preserve the identifiers of our inputs / outputs (by matching them
 to the inputs / outputs of the libraryPatch and upgrading individual properties).
 */
- (DEPatchInstance *)updateToMatchPrototype:(DEPatchInstance *)libraryPatch;

/*
 Keeps the editor data which applies to this instance (such as position) and takes the editorData
 of the updated main component which applies to all instances (such as libraryInfo)
 */
- (DEPatchEditorData *)upgradeEditorData:(DEPatchEditorData *)mainEditorData;
@end
