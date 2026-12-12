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

#import <EditorLib/DEPatchUpgradeOperation.h>
#import <Model/DELibraryInstance.h>

/**
 This is a base operation that handles upgrading a patch to another patch. This will usually be from the library
 (see DEPatchUpgradeReplaceWithLibraryVersionOperation) but can be overridden to special case upgrading a patch
 */
@interface DEPatchUpgradeReplaceWithPatchOperation : DEPatchUpgradeOperation

// Subclasses should override this method and return the patch that's eligible for upgrade
// This can return nil to no-op the operation if no patch is available for upgrade
+ (DELibraryInstance)replacementForUpgradeWithPatch:(DEPatchInstance *)patch
                                       patchLibrary:(DEPatchLibrary *)patchLibrary;

@end
