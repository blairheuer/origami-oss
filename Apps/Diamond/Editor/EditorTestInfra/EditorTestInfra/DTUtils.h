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

#include <string>

#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel+Search.h>

#import "DTComposition.h"

#define DEAssertEqualLayerHierarchies(m1, m2)                                                                          \
  XCTAssertEqualObjects(                                                                                               \
    m1, m2, @"The Layer Hierarchy %@ is not equal to %@", [m1 recursiveDescription], [m2 recursiveDescription])

template <typename T> DELibraryInstance DTPatchConvertToLibraryInstance(DEPatchLibrary *const l, T p)
{
  DTComposition c = DTComposition().child(p);
  auto compAndValues = c.buildCompositionAndValues(l);
  auto root = compAndValues.composition.root;

  auto instance = [root findPatchWithIdentifier:p.identifier()];

  id<DEPatchMain> main;
  NSString *const prototype = instance.prototype;
  if (prototype.length == 0) {
    // Making sure non-null for else if statements.
  } else if (auto *const documentComponent = [compAndValues.composition documentComponentWithPrototype:prototype]) {
    main = [DEComponentAndValues mainComponentModelWithFilteredStaticValuesFromPatch:documentComponent
                                                                   changedPortValues:nil
                                                                baseStaticPortValues:compAndValues.values
                                                              generateNewIdentifiers:NO];
  } else if (auto *const externalComponent = [compAndValues.composition externalComponentWithPrototype:prototype]) {
    main = externalComponent;
  }

  return DELibraryInstance {
    .instance = instance,
    .values = compAndValues.values,
    .main = main,
  };
}

namespace diamond::test {
diamond::engine::Dimension dimensionFromSizeDimension(const DTSizeDimension &d);
diamond::engine::DimensionVec2 dimensionVec2FromSize(const DTSize &s);
diamond::engine::FloatVec2 alignmentToFloatVec2(const DTAlign a);
bool caseInsensitiveCompare(const std::string &str1, const std::string &str2);
}
