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

#import <Model/DIdentifierMutableDictionary.h>

#pragma once

@class DEComponentAndValues;
@class DEComposition;
@class DEFileMetadata;
@class DEResourceInfo;
@class DEValue;
@class DEVariableValueItem;

@protocol DEBuiltinMainLookup;

NS_ASSUME_NONNULL_BEGIN
/**
 This lets us configure which migrations will occur
 based on Preferences, for example
 One we are happy and we are ready to commit
 This will go away and the migration will happen
 based on file version
*/
struct DEForcedMigrationsSettings { };

struct DEForcedMigrationResult {
  BOOL didAnythingChange = NO;

  DEComposition *composition = nil;
  DIdentifierDictionary<DEValue *> *rootValues = nil;
  DIdentifierDictionary<DEResourceInfo *> *rootResources = nil;
  NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues = nil;

  DIdentifierDictionary<DEValue *> *portValuesToAdd = nil;
  NSSet<NSNumber *> *portValuesToRemove = nil;

  NSSet<NSString *> *externalComponentsToRemove = nil;
};

typedef DEForcedMigrationResult (^DEForcedMigrationBlock)(DEForcedMigrationResult);

/**
 Call this method to perform any needed forced upgrades on the composition

 @param composition the initial composition.
 @param rootValues all ports and values dictionary needed to upgrade the intial composition.
 @param documentComponentsAndValues the existing document components and values of the composition (note: should be part of composition)
 @param fileMetadata contains the metadata like file version to determine if an which upgrade is needed.
 @param oldRootEditorData contains the older canvasStates metadata in case it needs to be migrated.
 @param variableValueItems the variableValueItems of the composition, if any
 @param rootResources the resources of the root
 @return an updated composition or the initial one if no changes were nedded.
 */
DEForcedMigrationResult
performForcedMigrationIfNeeded(DEComposition *const composition,
                               DIdentifierDictionary<DEValue *> *const rootValues,
                               NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                               DEFileMetadata *const fileMetadata,
                               NSDictionary<NSString *, id> *const oldRootEditorData,
                               NSArray<DEVariableValueItem *> *variableValueItems,
                               DIdentifierDictionary<DEResourceInfo *> *rootResources,
                               id<DEBuiltinMainLookup> builtinMainLookup,
                               DEForcedMigrationsSettings settings = {});

/**
 Validates the composition and updates it if it's able to fix it.

 @param composition the initial composition
 @param rootValues all portvalues needed to validate/upgrade the root initial composition
 @param rootResources the resources of the root
 @param documentComponentsAndValues composition.legacyDocumentComponents but with their values and resources (note: should be part of composition)
 @param error if the composition is not valid and cannot be fixed safely we return an error here.
 @return an upddated composition in case the inital one was not valid and the method was able to fix it.
 */
DEForcedMigrationResult
validateComposition(DEComposition *const composition,
                    DIdentifierDictionary<DEValue *> *const rootValues,
                    DIdentifierDictionary<DEResourceInfo *> *rootResources,
                    NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                    NSError **_Nullable error);

/**
 Merges the two methods:
 - performForcedMigrationIfNeeded
 - validateComposition

 Performs the forced migrations and validate and updates the composition if needed.

 @param composition the initial composition.
 @param rootValues all ports and values dictionary needed to upgrade the intial composition.
 @param documentComponentsAndValues the existing document components and values of the composition (note: should be part of composition)
 @param fileMetadata contains the metadata like file version to determine if an which upgrade is needed.
 @param oldRootEditorData contains the older canvasStates metadata in case it needs to be migrated.
 @param variableValueItems the variableValueItems of the composition, if any
 @param rootResources the resources of the root
 @param error if the composition is not valid and cannot be fixed safely we return an error here.
 @return an updated composition or the initial one if no changes were nedded.
 */
DEForcedMigrationResult
performMigrationIfNeededAndValidate(DEComposition *const composition,
                                    DIdentifierDictionary<DEValue *> *const rootValues,
                                    NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                                    DEFileMetadata *const fileMetadata,
                                    NSDictionary<NSString *, id> *const oldRootEditorData,
                                    NSArray<DEVariableValueItem *> *variableValueItems,
                                    DIdentifierDictionary<DEResourceInfo *> *rootResources,
                                    id<DEBuiltinMainLookup> builtinMainLookup,
                                    DEForcedMigrationsSettings settings,
                                    DEForcedMigrationBlock _Nullable additionalForcedUpgradeBlock,
                                    NSError **_Nullable error);

NS_ASSUME_NONNULL_END
