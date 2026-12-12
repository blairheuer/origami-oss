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

#import <Model/DComponentReference.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEExternalComponent;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DComponentReferenceMigrator

/// Handles migrating compositions that do not have component references on component
/// mains and instances by adding them.
D_FINAL_CLASS
@interface DComponentReferenceMigrator : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Create a migrator for the given composition. This can be used to migrate the entire composition
/// or to migrate a specific external component to put into the composition.
- (instancetype)initWithComposition:(DEComposition *)composition NS_DESIGNATED_INITIALIZER;
+ (instancetype)newWithComposition:(DEComposition *)composition;

/// Returns the composition with components migrated to have component references.
///
/// This currently migrates:
/// * All document component mains to have valid component references.
/// * All document component instances to have valid component references.
/// * All document components unlinked from other document components to have valid unlinked component references.
/// * All cached external component mains to have valid component references.
/// * All cached external component instances in root and document components to have valid component references.
/// * All cached external component instances in external components have valid component references.
/// * All cached external component dependency mains have valid component references.
///
/// This does NOT currently migrate:
/// * All document components unlinked from external components to have valid unlinked component references.
- (DEComposition *)migratedComposition;

/// Helper that migrates an external component recursively. This will do the following:
/// - Make sure that the external component has a valid component reference.
/// - Make sure that all component instances in the external component have valid component references.
/// - Recurse on all direct dependencies to ensure the same for all of them recursively.
- (DEExternalComponent *)migrateExternalComponentRecursively:(DEExternalComponent *)externalComponent;

/// Returns the tracked component reference that corresponds to the external component. Returns nil
/// if we do not have a component reference for the external component. This will not track the external
/// component and will not generate a new component reference.
- (nullable DComponentReference *)componentReferenceForTrackedExternalComponent:
  (DEExternalComponent *)externalComponent;

/// Returns the external component with all component references removed. Used when you need to compare
/// equality without worrying about whether the component has been updated to have component references.
+ (DEExternalComponent *)externalComponentWithoutComponentReferencesRecursively:
  (DEExternalComponent *)externalComponent;

/// Returns whether any of the external components (or their dependencies) need migration.
+ (BOOL)anyExternalComponentsNeedMigrationRecursively:(NSArray<DEExternalComponent *> *)externalComponents;

@end

#pragma mark - DComponentReferenceValidator

/// Handles validating compositions that have been migrated for component references.
D_FINAL_CLASS
@interface DComponentReferenceValidator : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Returns whether the composition has valid component references. Will set error if not valid.
///
/// This currently checks:
/// * All document component mains have valid component references.
/// * All document component instances have valid component references.
/// * All document components unlinked from other document components have valid unlinked component references.
/// * All cached external component mains have valid component references.
/// * All cached external component instances in root and document components have valid component references.
/// * All cached external component instances in external components to have valid component references.
/// * All cached external component dependency mains to have valid component references.
///
/// This does NOT currently check:
/// * All document components unlinked from external components have valid unlinked component references.
+ (BOOL)validateComposition:(DEComposition *)composition withError:(NSError *_Nullable __autoreleasing *_Nullable)error;

/// Same as above, but does not care about the error.
+ (BOOL)validateComposition:(DEComposition *)composition;

@end

NS_ASSUME_NONNULL_END
