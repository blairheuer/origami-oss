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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DEIdentifier.h>

#pragma mark - Move Direction

typedef NS_ENUM(NSUInteger, DEPortMoveDirection) {
  DEPortMoveDirectionUp,
  DEPortMoveDirectionDown,
  DEPortMoveDirectionTop,
  DEPortMoveDirectionBottom,
};

#pragma mark - DEInsertionModel + PortMoving

@class DEInsertionModel;
@class DEPatchInstance;

@interface DEInsertionModel (PortMoving)

/// Updates the current insertion model by moving an input from a particular in a particular direction.
/// This is intended to work on patches with untagged inputs variances.
- (DEInsertionModel *)modelByMovingPort:(DEIdentifier)port
                               forPatch:(DEPatchInstance *)patch
                              direction:(DEPortMoveDirection)direction;

@end
