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

#import "DEMCPInstanceTarget.h"

#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DECompactIdentifierResolution.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/PatchIndexPath.h>

static NSString *const kDEMCPRootContainer = @"root";

NS_ASSUME_NONNULL_BEGIN

DEPatchInstance *_Nullable DEMCPPatchForShortID(NSString *shortID,
                                                DEPatchContainer *container,
                                                DEModelController *modelController)
{
  DECompactIdentifierEntry *const entry =
    [[modelController compactIdentifierRegistryForContainer:container] resolveCompactString:shortID].resolvedEntry;
  return entry && entry.kind == DECompactIdentifierKindPatch ? [container findPatchWithIdentifier:entry.identifier]
                                                             : nil;
}

@interface DEMCPInstanceTarget ()
- (instancetype)initWithContainer:(nullable DEPatchContainer *)container
                        component:(nullable DEMCPDocumentComponent *)component
                     instancePath:(nullable DEPatchIndexPathModel *)instancePath
                     errorMessage:(nullable NSString *)errorMessage NS_DESIGNATED_INITIALIZER;
@end

@implementation DEMCPInstanceTarget

- (instancetype)initWithContainer:(nullable DEPatchContainer *)container
                        component:(nullable DEMCPDocumentComponent *)component
                     instancePath:(nullable DEPatchIndexPathModel *)instancePath
                     errorMessage:(nullable NSString *)errorMessage
{
  self = [super init];
  if (self) {
    _container = container;
    _component = component;
    _instancePath = instancePath;
    _errorMessage = [errorMessage copy];
  }
  return self;
}

+ (instancetype)_targetWithErrorMessage:(NSString *)errorMessage
{
  return [[self alloc] initWithContainer:nil component:nil instancePath:nil errorMessage:errorMessage];
}

+ (instancetype)targetWithArguments:(NSDictionary<NSString *, id> *)arguments
                    modelController:(DEModelController *)modelController
{
  DEComposition *const composition = modelController.composition;
  NSString *const containerName = DESafeString(arguments[@"container"]);
  if (!containerName) {
    return
      [self _targetWithErrorMessage:@"Missing `container`: \"root\" or a component prototype from list_components."];
  }
  const BOOL isRoot = [containerName isEqualToString:kDEMCPRootContainer];
  DEMCPDocumentComponent *const component =
    isRoot ? nil : [DEMCPDocumentComponent componentWithPrototype:containerName composition:composition];
  if (!isRoot && !component) {
    return [self
      _targetWithErrorMessage:[NSString
                                stringWithFormat:@"Unknown component: %@. Call list_components for the components.",
                                                 containerName]];
  }
  DEPatchContainer *const container = component ? component.component : composition.root;

  // Walk the path from the root: each instance must be a component instance in the container before it.
  NSArray *const steps = DESafeArray(arguments[@"path"]) ?: @[];
  diamond::engine::PatchIndexPath instancePath = diamond::engine::emptyPatchIndexPath();
  DEPatchContainer *pathContainer = composition.root;
  for (id step in steps) {
    NSString *const instanceID = DESafeString(DESafeDictionary(step)[@"instance"]);
    NSNumber *const loopIndex = DESafeNumber(DESafeDictionary(step)[@"loopIndex"]) ?: @0;
    DEPatchInstance *const instance =
      instanceID ? DEMCPPatchForShortID(instanceID, pathContainer, modelController) : nil;
    DEMCPDocumentComponent *const instanceComponent =
      instance ? [DEMCPDocumentComponent componentWithPrototype:instance.prototype composition:composition] : nil;
    if (!instanceComponent || loopIndex.integerValue < 0) {
      return [self
        _targetWithErrorMessage:
          [NSString stringWithFormat:@"`path` step %@ is not a component instance in %@ "
                                     @"(steps are { \"instance\": <id>, \"loopIndex\": <n> }, ids as read shows them).",
                                     instanceID ?: @"(missing instance)",
                                     DEMCPContainerKey(pathContainer)]];
    }
    instancePath = instancePath.child(instance.identifier, loopIndex.unsignedIntegerValue);
    pathContainer = instanceComponent.component;
  }
  if (steps.count > 0 && pathContainer != container) {
    return [self _targetWithErrorMessage:[NSString stringWithFormat:@"`path` leads to %@, not %@.",
                                                                    DEMCPContainerKey(pathContainer),
                                                                    containerName]];
  }
  if (steps.count == 0 && component && ![composition documentComponentWithPrototype:containerName] &&
      ![composition externalComponentWithPrototype:containerName]) {
    return [self
      _targetWithErrorMessage:[NSString stringWithFormat:@"%@ is only used inside another external component: pass the "
                                                         @"`path` of instances that leads to it.",
                                                         containerName]];
  }
  return [[self alloc]
    initWithContainer:container
            component:component
         instancePath:steps.count > 0 ? [DEPatchIndexPathModel modelWithEnginePatchIndexPath:instancePath] : nil
         errorMessage:nil];
}

@end

NS_ASSUME_NONNULL_END
