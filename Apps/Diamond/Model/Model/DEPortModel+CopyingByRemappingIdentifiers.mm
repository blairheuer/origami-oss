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

#import "DEPortModel+CopyingByRemappingIdentifiers.h"

#import <Foundation/Foundation.h>

#import <Model/DEValue.h>

@implementation DEPortModel (CopyingByRemappingIdentifiers)

- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  DEIdentifier portID = map(self.identifier);
  DEValue *defaultValue = [self.defaultValue valueWithSourcePortID:portID];
  return [[DEPortModel alloc] initWithName:self.name
                                identifier:portID
                                       tag:self.tag
                                  typeInfo:self.typeInfo
                              defaultValue:defaultValue
                                editorData:self.editorData
                              loopBehavior:self.loopBehavior
                             virtualPortID:self.virtualPortID];
}

@end
