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

#import "DEComposition+TestUtils.h"

#import <Model/DECommonPatches.h>

NS_ASSUME_NONNULL_BEGIN

NSString *DEDocumentComponentPrototypeWithName(NSString *const name)
{
  return [NSString stringWithFormat:@"%@.%@", DEPatchPrototypeLocalComponentPrefix, name];
}

NSString *DEExternalComponentPrototypeWithName(NSString *const name, NSString *const systemID)
{
  return [NSString stringWithFormat:@"%@.%@", systemID, name];
}

@implementation DEComposition (TestUtils)

- (nullable DEComponent *)componentByTestName:(NSString *)testName
{
  return [self documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(testName)];
}

- (nullable DEExternalComponent *)externalComponentByTestName:(NSString *)testName systemID:(NSString *)systemID
{
  return [self externalComponentWithPrototype:DEExternalComponentPrototypeWithName(testName, systemID)];
}

@end

NS_ASSUME_NONNULL_END
