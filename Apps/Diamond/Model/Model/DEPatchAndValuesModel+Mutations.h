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

#import <Model/DEPatchAndValuesModel.h>

@class DEComponentUpgradeResult;
@class DEPatchModel;
@class DEResourceInfo;
@class DEValue;

@interface DEPatchAndValuesModel (Mutations)

#pragma mark - Simple Mutations

- (instancetype)modelByAddingValues:(NSDictionary<NSNumber * /* portIdentifier */, DEValue *> *)additionalValues;
/**
 This returns a new model with the new values. It discards any previous values it previously had instead
 of merging them. If you want to merge them call -modelByAddingValues: instead.
 */
- (instancetype)modelWithValues:(DIdentifierDictionary<DEValue *> *)values;
- (instancetype)modelWithPatch:(DEPatchModel *)patch;
- (instancetype)modelWithResources:(NSArray<DEResourceInfo *> *)resources;

/*
 This returns a new PortAndValuesModel which uses the upgraded patch and incorporates the upgrade's port value changes.
 */
- (instancetype)modelAfterUpgrade:(DEComponentUpgradeResult *)upgrade;

@end
