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

#import "DEValue+Classifications.h"

#import <Foundation/Foundation.h>

#import <diamond/foundation/types.h>

@implementation DEValue (Classifications)

- (BOOL)isEnum
{
  return DEValueTypeIsEnum(self.type, self.subtype);
}

- (BOOL)isLayerID
{
  return DEValueTypeIsLayerID(self.type, self.subtype);
}

- (BOOL)isPulse
{
  return DEValueTypeIsPulse(self.type, self.subtype);
}

- (BOOL)isAbleToReferenceResources
{
  return diamond::engine::typeIsAbleToReferenceResources(self.type);
}

@end
