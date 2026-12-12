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

#import "DEInsertionModel+PortMoving.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>

@implementation DEInsertionModel (PortMoving)

- (DEInsertionModel *)modelByMovingPort:(DEIdentifier)port
                               forPatch:(DEPatchInstance *)patch
                              direction:(DEPortMoveDirection)direction
{
  // Only allow on patches that have input port variance.
  if (!patch.hasInputCountVariance) {
    return self;
  }

  NSMutableArray<DEPortModel *> *untaggedInputs = [NSMutableArray arrayWithArray:patch.untaggedInputs];
  NSUInteger fromIndex = [untaggedInputs
    indexOfObjectPassingTest:^BOOL(DEPortModel *_Nonnull portModel, NSUInteger idx, BOOL *_Nonnull stop) {
      return portModel.identifier == port;
    }];
  if (fromIndex == NSNotFound) {
    return self;
  }

  // Calculate the new index based on direction
  NSUInteger toIndex = NSNotFound;
  NSUInteger untaggedInputsCount = untaggedInputs.count;
  switch (direction) {
    case DEPortMoveDirectionTop:
      toIndex = 0;
      break;
    case DEPortMoveDirectionUp:
      toIndex = fromIndex == 0 ? (untaggedInputsCount - 1) : (fromIndex - 1);
      break;
    case DEPortMoveDirectionDown:
      toIndex = (fromIndex + 1) % untaggedInputsCount;
      break;
    case DEPortMoveDirectionBottom:
      toIndex = untaggedInputsCount - 1;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPortMoveDirection, direction);
      break;
  }
  if (toIndex == NSNotFound || toIndex == fromIndex) {
    return self;
  }

  // Swap order.
  DEPortModel *portToMove = [untaggedInputs objectAtIndex:fromIndex];
  [untaggedInputs removeObjectAtIndex:fromIndex];
  [untaggedInputs insertObject:portToMove atIndex:toIndex];

  // Replace untagged inputs in existing array if there are other tagged inputs.
  NSArray<DEPortModel *> *updatedInputs;
  if (untaggedInputsCount == patch.inputs.count) {
    updatedInputs = untaggedInputs.copy;
  } else {
    NSMutableArray<DEPortModel *> *allInputs = [NSMutableArray arrayWithArray:patch.inputs];
    NSMutableIndexSet *untaggedIndexes = [NSMutableIndexSet new];
    [allInputs enumerateObjectsUsingBlock:^(DEPortModel *_Nonnull portModel, NSUInteger idx, BOOL *_Nonnull stop) {
      if (portModel.tag == DEIdentifierInvalid) {
        [untaggedIndexes addIndex:idx];
      }
    }];
    [allInputs replaceObjectsAtIndexes:untaggedIndexes withObjects:untaggedInputs];
    updatedInputs = allInputs.copy;
  }

  // Mutate insertion model.
  return [self modelByUpdatingSubpatch:[patch modelWithInputs:updatedInputs]];
}

@end
