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

#import "DEInsertionModel+PrettyPrint.h"

#import <EditorModel/DEComponentConflictBehavior.h>
#import <Model/DEComposition.h>
#import <Model/DELayerHierarchy+PrettyPrint.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEInsertionModel (PrettyPrint)

- (NSString *)prettyPrint
{
  return [self prettyPrintWithComposition:nil];
}

- (NSString *)prettyPrintWithComposition:(nullable DEComposition *)composition
{
  NSMutableString *result = [NSMutableString string];
  [result appendString:@"Insertion Model:\n"];
  [result appendString:@"================\n"];

  // Patch information
  if (self.patch) {
    [result appendFormat:@"Patch: \"%@\" (ID: %llu)\n", self.patch.name ?: @"<unnamed>", self.patch.identifier];
  } else {
    [result appendString:@"Patch: <none>\n"];
  }

  // Canvas state
  if (self.canvasState != DEIdentifierInvalid) {
    [result appendFormat:@"Canvas State: %llu\n", self.canvasState];
  }

  // Components
  NSUInteger totalComponents = 0;
  if (self.insertedComponents.count > 0) {
    [result appendFormat:@"Inserted Components (%lu):\n", (unsigned long)self.insertedComponents.count];
    for (NSString *key in self.insertedComponents) {
      [result appendFormat:@"  + \"%@\"\n", key];
    }
    totalComponents += self.insertedComponents.count;
  }

  if (self.changedComponents.count > 0) {
    [result appendFormat:@"Changed Components (%lu):\n", (unsigned long)self.changedComponents.count];
    for (NSString *key in self.changedComponents) {
      [result appendFormat:@"  ~ \"%@\"\n", key];
    }
    totalComponents += self.changedComponents.count;
  }

  if (self.changedExternalComponents.count > 0) {
    [result appendFormat:@"Changed External Components (%lu):\n", (unsigned long)self.changedExternalComponents.count];
    for (NSString *key in self.changedExternalComponents) {
      [result appendFormat:@"  ~ \"%@\" (external)\n", key];
    }
    totalComponents += self.changedExternalComponents.count;
  }

  if (self.deletedComponents.count > 0) {
    [result appendFormat:@"Deleted Components (%lu):\n", (unsigned long)self.deletedComponents.count];
    for (NSString *key in self.deletedComponents) {
      [result appendFormat:@"  - \"%@\"\n", key];
    }
    totalComponents += self.deletedComponents.count;
  }

  if (totalComponents == 0) {
    [result appendString:@"Components: <none>\n"];
  }

  // Values and other elements (just counts for brevity)
  if (self.values.count > 0) {
    [result appendFormat:@"Values: %lu port value(s)\n", (unsigned long)self.values.count];
  }

  if (self.portValuesToRemove.count > 0) {
    [result appendFormat:@"Port Values to Remove: %lu\n", (unsigned long)self.portValuesToRemove.count];
  }

  if (self.resources.count > 0) {
    [result appendFormat:@"Resources: %lu resource(s)\n", (unsigned long)self.resources.count];
  }

  if (self.focus) {
    [result appendString:@"Focus: <specified>\n"];
  }

  // Behavioral settings
  NSString *undoBehaviorStr =
    (self.undoBehavior == DEUndoBehaviorCreateUndoPoint) ? @"CreateUndoPoint" : @"CoalesceWithNext";
  [result appendFormat:@"Undo Behavior: %@\n", undoBehaviorStr];

  NSString *conflictBehaviorStr;
  switch (self.componentConflictBehavior) {
    case DEComponentConflictBehaviorFail:
      conflictBehaviorStr = @"Fail";
      break;
    case DEComponentConflictBehaviorUnlinkIncomingAndAddAsNewDocumentComponent:
      conflictBehaviorStr = @"UnlinkIncomingAndAddAsNewDocumentComponent";
      break;
    case DEComponentConflictBehaviorDiscardIncomingAndUpgradeInstancesToComponentAlreadyInComposition:
      conflictBehaviorStr = @"DiscardIncomingAndUpgradeInstancesToComponentAlreadyInComposition";
      break;
    case DEComponentConflictBehaviorDiscardExistingAndUpgradeInstancesToIncomingComponent:
      conflictBehaviorStr = @"DiscardExistingAndUpgradeInstancesToIncomingComponent";
      break;
    default:
      conflictBehaviorStr = @"Unknown";
      break;
  }
  [result appendFormat:@"Component Conflict Behavior: %@\n", conflictBehaviorStr];

  // List all patches in the component
  if (self.patch.patchGraph.patches.count > 0) {
    [result appendFormat:@"Patches (%lu):\n", (unsigned long)self.patch.patchGraph.patches.count];
    for (DEPatchInstance *subpatch in self.patch.patchGraph.patches) {
      NSMutableArray<NSString *> *attributes = [NSMutableArray array];

      if (subpatch.isLocalComponent) {
        [attributes addObject:@"local component"];
      }
      if (subpatch.isComponent) {
        [attributes addObject:@"component"];
      }
      if (subpatch.isGroup) {
        [attributes addObject:@"group"];
      }
      if (subpatch.isLayer) {
        [attributes addObject:@"layer"];
      }
      if (subpatch.isArtboard) {
        [attributes addObject:@"artboard"];
      }
      if (subpatch.isText) {
        [attributes addObject:@"text"];
      }
      if (subpatch.isVirtualLayer) {
        [attributes addObject:@"virtual layer"];
      }
      if (subpatch.isInteraction) {
        [attributes addObject:@"interaction"];
      }
      if (subpatch.isComment) {
        [attributes addObject:@"comment"];
      }

      NSString *patchType = attributes.count > 0 ? [attributes componentsJoinedByString:@", "] : @"patch";
      [result appendFormat:@"  • (%@) \"%@\" (ID: %llu, Type: %@)\n",
                           patchType,
                           subpatch.name ?: @"<unnamed>",
                           subpatch.identifier,
                           subpatch.prototype ?: @"<none>"];

      // For local component instances, show their internal structure if composition is available
      if (subpatch.isLocalComponent) {
        [result appendFormat:@"    → References component prototype: %@\n", subpatch.prototype ?: @"<unknown>"];

        if (composition && subpatch.prototype) {
          DEComponent *componentDefinition = [composition documentComponentWithPrototype:subpatch.prototype];
          if (componentDefinition) {
            // Show internal patches
            if (componentDefinition.patchGraph.patches.count > 0) {
              [result appendFormat:@"    Internal Patches (%lu):\n",
                                   (unsigned long)componentDefinition.patchGraph.patches.count];
              for (DEPatchInstance *internalPatch in componentDefinition.patchGraph.patches) {
                NSMutableArray<NSString *> *internalAttributes = [NSMutableArray array];

                if (internalPatch.isLocalComponent) {
                  [internalAttributes addObject:@"local component"];
                }
                if (internalPatch.isComponent) {
                  [internalAttributes addObject:@"component"];
                }
                if (internalPatch.isGroup) {
                  [internalAttributes addObject:@"group"];
                }
                if (internalPatch.isLayer) {
                  [internalAttributes addObject:@"layer"];
                }
                if (internalPatch.isArtboard) {
                  [internalAttributes addObject:@"artboard"];
                }
                if (internalPatch.isText) {
                  [internalAttributes addObject:@"text"];
                }
                if (internalPatch.isVirtualLayer) {
                  [internalAttributes addObject:@"virtual layer"];
                }
                if (internalPatch.isInteraction) {
                  [internalAttributes addObject:@"interaction"];
                }
                if (internalPatch.isComment) {
                  [internalAttributes addObject:@"comment"];
                }

                NSString *internalPatchType =
                  internalAttributes.count > 0 ? [internalAttributes componentsJoinedByString:@", "] : @"patch";
                [result appendFormat:@"      - (%@) \"%@\" (ID: %llu, Type: %@)\n",
                                     internalPatchType,
                                     internalPatch.name ?: @"<unnamed>",
                                     internalPatch.identifier,
                                     internalPatch.prototype ?: @"<none>"];
              }
            } else {
              [result appendString:@"    Internal Patches: <none>\n"];
            }

            // Show internal layer hierarchy
            NSString *internalHierarchyOutput =
              [componentDefinition.layerHierarchy prettyPrintWithPatchGraph:componentDefinition.patchGraph];
            if (internalHierarchyOutput && internalHierarchyOutput.length > 0) {
              [result appendString:@"    Internal Layer Hierarchy:\n"];
              // Indent each line of the hierarchy output
              NSArray<NSString *> *hierarchyLines = [internalHierarchyOutput componentsSeparatedByString:@"\n"];
              for (NSString *line in hierarchyLines) {
                if (line.length > 0) {
                  [result appendFormat:@"      %@\n", line];
                }
              }
            }
          } else {
            [result appendString:@"    → Component definition not found in composition\n"];
          }
        } else {
          [result appendString:@"    → To see internal structure, use prettyPrintWithComposition:\n"];
        }
      }
    }
  } else {
    [result appendString:@"Component Patches: <none>\n"];
  }

  [result appendString:@"\n"];
  NSString *hierarchyOutput = [self.patch.layerHierarchy prettyPrintWithPatchGraph:self.patch.patchGraph];
  [result appendFormat:@"%@", hierarchyOutput];

  return [result copy];
}

@end

NS_ASSUME_NONNULL_END
