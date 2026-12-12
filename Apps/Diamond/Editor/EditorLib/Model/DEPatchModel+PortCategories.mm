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

#import "DEPatchModel+PortCategories.h"

#import <Utils/NSMutableDictionary+DAdditions.h>

NSString *const DEPortCategoryUncategorized = @"";

@implementation DEPatchInstance (PortCategories)

- (NSDictionary<NSString *, NSArray<DEPortModel *> *> *)categorizedInputPorts
{
  return [self categorizedInputPortsPassingTest:nil];
}

- (NSDictionary<NSString *, NSArray<DEPortModel *> *> *)categorizedInputPortsPassingTest:(DEPortFilterBlock)test
{
  return [self categorizePorts:self.inputs filter:test];
}

- (NSDictionary<NSString *, NSArray<DEPortModel *> *> *)categorizedOutputPortsPassingTest:(DEPortFilterBlock)test
{
  return [self categorizePorts:self.outputs filter:test];
}

- (NSDictionary<NSString *, NSArray<DEPortModel *> *> *)categorizePorts:(NSArray<DEPortModel *> *)ports
                                                                 filter:(DEPortFilterBlock)filter
{
  NSMutableDictionary<NSString *, NSMutableArray<DEPortModel *> *> *portModelsByCategory =
    [NSMutableDictionary dictionary];
  for (DEPortModel *port in ports) {
    if (filter && !filter(port)) {
      continue;
    }
    NSString *category = port.editorData.category;
    category = category.length ? category : DEPortCategoryUncategorized;

    NSMutableArray<DEPortModel *> *portsForCategory = [portModelsByCategory objectForKey:category
                                                                        insertingDefault:^{
                                                                          return [NSMutableArray new];
                                                                        }];
    [portsForCategory addObject:port];
  }
  return portModelsByCategory;
}

@end
