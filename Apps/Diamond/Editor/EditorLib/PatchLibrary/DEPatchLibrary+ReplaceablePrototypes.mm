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

#import "DEPatchLibrary+ReplaceablePrototypes.h"

#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchLibrary (ReplaceablePrototypes)

- (NSSet<NSString *> *)_setWithReplaceablesFromModel:(DEPatchLibraryMain *)base
                                                type:(DEValueType)type
                                             subtype:(DEValueSubtype)subtype
{
  NSMutableSet<NSString *> *mutableSet = [NSMutableSet set];
  for (NSString *prototypeKey in base.replaceableBuiltins) {
    if ([prototypeKey isEqualToString:base.libraryInfo.prototype]) {
      // Skip the current prototype.
      continue;
    }

    DEPatchLibraryMain *alternative = [self variantPatchForPrototype:prototypeKey
                                                        withPortType:type
                                                   preferPortSubtype:subtype];
    if (alternative) {
      // There exists a variant with this type, so it qualifies
      [mutableSet addObject:prototypeKey];
    }
  }
  return mutableSet;
}

- (NSArray<DEPatchLibraryMain *> *)replaceablePrototypesFromSelection:(NSArray<DEPatchInstance *> *)patchSelection
{
  NSMutableSet<NSString *> *validReplaceables;
  for (DEPatchInstance *patch in patchSelection) {
    DEPatchLibraryMain *currentComponent = [self defaultMainForPrototype:patch.prototype];
    if (!validReplaceables) {
      validReplaceables = [[NSMutableSet alloc] initWithSet:[self _setWithReplaceablesFromModel:currentComponent
                                                                                           type:patch.typeVariant
                                                                                        subtype:patch.subtypeVariant]];
    } else {
      NSSet *tmpReplaceables = [self _setWithReplaceablesFromModel:currentComponent
                                                              type:patch.typeVariant
                                                           subtype:patch.subtypeVariant];
      [validReplaceables intersectSet:tmpReplaceables];
    }
  }

  NSArray<DEPatchLibraryMain *> *result = [validReplaceables.allObjects map:^DEPatchLibraryMain *(NSString *prototype) {
    return [self defaultMainForPrototype:prototype];
  }];
  result = [result sortedArrayUsingComparator:^NSComparisonResult(DEPatchLibraryMain *_Nonnull obj1,
                                                                  DEPatchLibraryMain *_Nonnull obj2) {
    return [obj1.libraryInfo.name localizedStandardCompare:obj2.libraryInfo.name];
  }];
  return result;
}

@end
