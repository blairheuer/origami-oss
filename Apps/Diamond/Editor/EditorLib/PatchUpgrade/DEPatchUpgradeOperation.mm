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

#import "DEPatchUpgradeOperation.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation DEPatchUpgradeOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  // By default all operations have a chance to upgrade patches, but certain operations can override this to filter out patches
  return YES;
}

+ (DEPatchUpgradeResult *)performUpgradeOnPatch:(DEPatchInstance *)patch
                                  identifierMap:(DEIdentifierMap)identifierMap
                                  originalPatch:(DEPatchInstance *)original
                                      container:(nullable DEPatchContainer *)container
                 currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  DEReportMustFix(@"The base class should never be invoked and should be subclassed");
  return nil;
}

@end
