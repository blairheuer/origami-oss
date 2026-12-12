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

#import "DEInsertionModel+TestUtils.h"

#import <EditorLib/DECanvasProperty.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>

@implementation DEInsertionModel (TestUtils)

// Compares DEPatchModel objects while being agnostic to the order of certain properties, as we do not care about
// the order when determining correctness.
+ (BOOL)_patchModel:(DEPatchModel *)patch isEqual:(DEPatchModel *)other
{
  if (patch == other) {
    return YES;
  }

  if (patch.identifier != other.identifier || patch.inputs.count != other.inputs.count ||
      patch.outputs.count != other.outputs.count || patch.subpatches.count != other.subpatches.count ||
      patch.connections.count != other.connections.count) {
    return NO;
  }

  // Confirm ports are the same.
  if (![self _patchPorts:patch.inputs isEqualToPatchPorts:other.inputs] ||
      ![self _patchPorts:patch.outputs isEqualToPatchPorts:other.outputs]) {
    return NO;
  }

  // Compare subpatches, but ignore the ordering.
  NSComparisonResult (^patchCompare)(DEPatchModel *, DEPatchModel *) =
    ^NSComparisonResult(DEPatchModel *a, DEPatchModel *b) {
      return [@(a.identifier) compare:@(b.identifier)];
    };
  NSArray *patchSubpatchesSorted = [patch.subpatches sortedArrayUsingComparator:patchCompare];
  NSArray *otherSubpatchesSorted = [other.subpatches sortedArrayUsingComparator:patchCompare];
  for (int i = 0; i < patchSubpatchesSorted.count; i++) {
    if (![self _patchModel:patchSubpatchesSorted[i] isEqual:otherSubpatchesSorted[i]]) {
      return NO;
    }
  }

  // Compare connections, but ignore the ordering.
  NSComparisonResult (^connectionCompare)(DEConnectionModel *, DEConnectionModel *) =
    ^NSComparisonResult(DEConnectionModel *a, DEConnectionModel *b) {
      NSComparisonResult comparison = [@(a.fromPort) compare:@(b.fromPort)];
      if (comparison == NSOrderedSame) {
        comparison = [@(a.toPort) compare:@(b.toPort)];
      }
      return comparison;
    };
  NSArray *patchConnectionsSorted = [patch.connections sortedArrayUsingComparator:connectionCompare];
  NSArray *otherConnectionsSorted = [other.connections sortedArrayUsingComparator:connectionCompare];
  for (int i = 0; i < patchConnectionsSorted.count; i++) {
    DEConnectionModel *patchConnection = patchConnectionsSorted[i];
    DEConnectionModel *otherConnection = otherConnectionsSorted[i];
    if (![patchConnection isEqual:otherConnection]) {
      return NO;
    }
  }

  return YES;
}

+ (BOOL)_patchPorts:(NSArray *)patchPorts isEqualToPatchPorts:(NSArray *)otherPorts
{
  if (patchPorts.count != otherPorts.count) {
    return NO;
  }

  NSComparisonResult (^portCompare)(DEPortModel *, DEPortModel *) =
    ^NSComparisonResult(DEPortModel *a, DEPortModel *b) {
      return [@(a.identifier) compare:@(b.identifier)];
    };
  NSArray *patchInputsSorted = [patchPorts sortedArrayUsingComparator:portCompare];
  NSArray *otherInputsSorted = [otherPorts sortedArrayUsingComparator:portCompare];

  for (int i = 0; i < patchInputsSorted.count; i++) {
    DEPortModel *patchPort = patchInputsSorted[i];
    DEPortModel *otherPort = otherInputsSorted[i];
    // Just compare port identifiers for simplicity.
    if (patchPort.identifier != otherPort.identifier) {
      return NO;
    }
  }

  return YES;
}

+ (BOOL)_insertionModel:(DEInsertionModel *)insertion isEqualToInsertionModel:(DEInsertionModel *)other
{
  return (insertion.values == other.values || [insertion.values isEqualToDictionary:other.values]) &&
    (insertion.patch == other.patch || [self _patchModel:other.patch isEqual:other.patch]) &&
    (insertion.focus == other.focus || [insertion.focus isEqual:other.focus]);
}

- (nullable DEValue *)valueFromProperty:(nonnull DECanvasProperty *)property
{
  return self.values[@(property.layerPort.identifier)];
}

@end
