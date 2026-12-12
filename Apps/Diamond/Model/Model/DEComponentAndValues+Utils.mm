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

#import "DEComponentAndValues+Utils.h"

#import <Model/DComponentReference+Utils.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchContainer+Selection.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/core/didentifier_component_mapping.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentAndValues (Utils)

- (instancetype)withUpdatedMain:(DEComponent *)main
{
  return [[DEComponentAndValues alloc] initWithMain:main staticValues:self.staticValues resources:self.resources];
}

+ (DEComponentAndValues *)
  mainComponentModelWithFilteredStaticValuesFromPatch:(DEComponent *)componentPatch
                                    changedPortValues:(nullable NSDictionary<NSNumber *, DEValue *> *)portValues
                                 baseStaticPortValues:(nullable DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                               generateNewIdentifiers:(BOOL)generateNewIdentifiers
                                            resources:(nullable DIdentifierDictionary<DEResourceInfo *> *)resources
{
  DIdentifierDictionary<DEValue *> *staticValues = findAllStaticValues(
    componentPatch, portValues ?: @{}, nil, baseStaticPortValues ?: [DIdentifierDictionary new], nil, nil);

  if (DEPortModel *enablePort = [componentPatch findEnabledPort]) {
    if (auto enableValue = portValues[@(enablePort.identifier)] ?: baseStaticPortValues[enablePort.identifier]) {
      if (enableValue.boolValue) {
        // If the default value of the enable port on the component is false, but the instance we're extracting from is true
        // let's change the default value to true.
        if (![enablePort.defaultValue isEqualToDEValue:enableValue]) {
          enablePort = [enablePort modelWithDefaultValue:enableValue];
          componentPatch = [componentPatch modelByUpdatingPort:enablePort];
        }
      }
    }
  }

  DEComponent *main = componentPatch;
  DEComponent *updatedMain = main;
  if (generateNewIdentifiers) {
    // Here we make new identifiers for the main. We do this as if componentPatch was an instance. The new main
    // will have IDs that could be mapped back to that original instance
    DEIdentifierMap mapFunction = DEIdentifierMapForReshufflingNotForLocalComponents();

    // Update main
    updatedMain = [main copyByApplyingIdentifierMap:mapFunction];

    // Remap the port values
    staticValues =
      remapPortValuesWithPreviousPatchGraph(staticValues,
                                            main.patchGraph,
                                            mapFunction,
                                            main.identifier, // Remap any layer values referencing the old main...
                                            updatedMain.identifier // to the updated master.
      );
  } else {
    // Not remapping, so just validate the port values.
    staticValues = validatePortValueWithPatchGraph(staticValues, main.patchGraph);
  }

  return [[DEComponentAndValues alloc] initWithMain:updatedMain staticValues:staticValues resources:resources];
}

+ (DEComponentAndValues *)
  mainComponentModelWithFilteredStaticValuesFromPatch:(DEComponent *)componentPatch
                                    changedPortValues:(nullable NSDictionary<NSNumber *, DEValue *> *)portValues
                                 baseStaticPortValues:(nullable DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                               generateNewIdentifiers:(BOOL)generateNewIdentifiers
{
  return [[self class] mainComponentModelWithFilteredStaticValuesFromPatch:componentPatch
                                                         changedPortValues:portValues
                                                      baseStaticPortValues:baseStaticPortValues
                                                    generateNewIdentifiers:generateNewIdentifiers
                                                                 resources:nil];
}

- (NSString *)publishedPrototypeUsingSystemID:(NSString *)systemID addPlatform:(BOOL)addPlatform
{
  NSString *newPrototypeName = systemID;
  if (![newPrototypeName hasSuffix:@"."]) {
    newPrototypeName = [newPrototypeName stringByAppendingString:@"."];
  }
  // Add the platform if desired
  if (addPlatform) {
    if (auto platform = self.editorData.libraryInfo.platform) {
      newPrototypeName = [newPrototypeName stringByAppendingFormat:@"%@.", platform];
    }
  }
  NSString *patchName =
    [[self.name componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
      componentsJoinedByString:@""];
  newPrototypeName = [newPrototypeName stringByAppendingString:patchName];
  return newPrototypeName;
}

@end

@implementation DEExternalComponent (Mutations)

- (instancetype)externalComponentWithComponentReference:(DComponentReference *)componentReference
{
  if ([componentReference isEqual:self.component.componentReference]) {
    return self;
  }
  return [[DEExternalComponent alloc]
     initWithContainer:[self.container
                         withUpdatedMain:[self.container.component modelWithComponentReference:componentReference]]
    directDependencies:self.directDependencies];
}

/// Helper for the function below to check whether we know enough to return the result.
NS_INLINE BOOL _shouldReturnResult(const std::optional<BOOL> &result)
{
  // We want to return the result if either (1) we know we do not have information to determine
  // upgrade and thus want to return that we do not know (with std::nullopt) or (2) we know that
  // we need to upgrade based on this result, so the component definitely needs to upgrade, so
  // we can return that immediately. Otherwise, if the result was NO, then we will need to keep
  // checking other things, so we should not return.
  return !result.has_value() || *result;
}

- (std::optional<BOOL>)shouldUpgradeToExternalComponentUsingComponentReferences:(DEExternalComponent *)other
{
  // Check if this component reference should upgrade to the other component reference.
  const auto result = [self.componentReference shouldUpgradeToOtherComponentReference:other.componentReference];
  if (_shouldReturnResult(result)) {
    return result;
  }
  // If we get here, then we were able to determine whether to upgrade and decided not to based
  // on the versions being equal, so now need to check that there are no dependent components
  // that have a different version, requiring us to be seen as requiring an upgrade.

  // First, we want to make sure that all the dependencies are the same. They should be, but just
  // double check and return that we cannot determine upgrade if they do not match.
  NSSet<NSString *> *const directDependencyKeys = [NSSet setWithArray:self.directDependencies.allKeys];
  NSSet<NSString *> *const otherDirectDependencyKeys = [NSSet setWithArray:other.directDependencies.allKeys];
  if (![directDependencyKeys isEqualToSet:otherDirectDependencyKeys]) {
    return std::nullopt;
  }

  // Now we want to check each direct dependency recursively, using the keys to look up pairs to compare.
  for (NSString *const key in directDependencyKeys) {
    auto *const directDependency = self.directDependencies[key];
    auto *const otherDirectDependency = other.directDependencies[key];
    const auto recursiveResult =
      [directDependency shouldUpgradeToExternalComponentUsingComponentReferences:otherDirectDependency];
    if (_shouldReturnResult(recursiveResult)) {
      return recursiveResult;
    }
    // If we got here, then this dependency (and its recursive dependencies) determined that it
    // did not need an upgrade, so we will continue checking other dependencies.
  }

  // If we get here, then this and nothing recursively determined that it needed to upgrade (or
  // that it could not determine whether to upgrade), so we can say that this does not need upgrade.
  return NO;
}

@end

NS_ASSUME_NONNULL_END
