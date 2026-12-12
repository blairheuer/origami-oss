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

#import "DEResourceUsage+Mutations.h"

@implementation DEResourceUsage (Mutations)

- (instancetype)resourceUsageWithType:(DEResourceUsageType)type
{
  return [[DEResourceUsage alloc] initWithOpaque:self.opaque
                                            type:type
                                           ports:self.ports
                                      containers:self.containers
                                      components:self.components];
}

- (instancetype)resourceUsageWithPorts:(NSArray<NSNumber *> *)ports
{
  return [[DEResourceUsage alloc] initWithOpaque:self.opaque
                                            type:self.type
                                           ports:ports
                                      containers:self.containers
                                      components:self.components];
}

- (instancetype)resourceUsageWithContainers:(NSArray<DEPatchContainer *> *)containers
{
  return [[DEResourceUsage alloc] initWithOpaque:self.opaque
                                            type:self.type
                                           ports:self.ports
                                      containers:containers
                                      components:self.components];
}

- (instancetype)resourceUsageWithComponents:(NSArray<DEComponent *> *)components
{
  return [[DEResourceUsage alloc] initWithOpaque:self.opaque
                                            type:self.type
                                           ports:self.ports
                                      containers:self.containers
                                      components:components];
}

@end
