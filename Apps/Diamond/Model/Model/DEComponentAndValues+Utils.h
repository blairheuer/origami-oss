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

#import <optional>

#import <CoreGraphics/CGGeometry.h>
#import <Foundation/Foundation.h>

#import <Model/DELibraryInstance.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentAndValues (Utils)

- (instancetype)withUpdatedMain:(DEComponent *)main;

/**
 This returns a patch and value model used to store in the local component patch library

 @param patch The local component patch to inspect
 @param changedPortValues The port values which should be read first, such as from an insertion model which isn't committed yet
 @param changedPortValues The port values which should be read first, such as from an insertion model which isn't committed yet
 @param baseStaticPortValues The static values usually from PortValuesManager. These are read if the portValue isn't in changedPortValues
 @param generateNewIdentifiers If true, then the new main component will have a different identifier. This is used when creating a main from an instance in upgrade code.
 @param resources Optional resources to include as part of the component.
 @return DEComponentAndValues to be stored in the local component patch library
 */
+ (DEComponentAndValues *)
  mainComponentModelWithFilteredStaticValuesFromPatch:(DEComponent *)componentPatch
                                    changedPortValues:(nullable NSDictionary<NSNumber *, DEValue *> *)portValues
                                 baseStaticPortValues:(nullable DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                               generateNewIdentifiers:(BOOL)generateNewIdentifiers
                                            resources:(nullable DIdentifierDictionary<DEResourceInfo *> *)resources;

/**
Convenience method ignoring resources for mainComponentModelWithFilteredStaticValuesFromPatch:changedPortValues:baseStaticPortValues:generateNewIdentifiers:resources
 */
+ (DEComponentAndValues *)
  mainComponentModelWithFilteredStaticValuesFromPatch:(DEComponent *)componentPatch
                                    changedPortValues:(nullable NSDictionary<NSNumber *, DEValue *> *)portValues
                                 baseStaticPortValues:(nullable DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                               generateNewIdentifiers:(BOOL)generateNewIdentifiers;

- (NSString *)publishedPrototypeUsingSystemID:(NSString *)systemID addPlatform:(BOOL)addPlatform;
@end

@interface DEExternalComponent (Mutations)

/// Returns a copy of the external component with the component reference.
- (instancetype)externalComponentWithComponentReference:(DComponentReference *)componentReference;

/// Returns whether this external component should upgrade to the other external component.
/// This will look at the version of this component and also recurse on all dependencies.
- (std::optional<BOOL>)shouldUpgradeToExternalComponentUsingComponentReferences:(DEExternalComponent *)other;

@end

NS_ASSUME_NONNULL_END
