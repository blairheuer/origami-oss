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

#import <XCTest/XCTest.h>

#import <diamond/foundation/graph.h>

using namespace diamond::engine;

@interface ModelLayerTests : XCTestCase

@end

@implementation ModelLayerTests

- (void)testDefaultValues {
  const ModelLayer layer;
  const std::vector<ModelLayer> empty;
  XCTAssertEqual(layer.identifier, IDInvalid);
  XCTAssertEqual(layer.sublayers, empty);
  XCTAssertEqual(layer.maskedLayers, empty);
}

- (void)testLayersWithDifferentIdentifiersAreNotEqual {
  ModelLayer layer1;
  ModelLayer layer2;
  layer1.identifier = 1;
  layer2.identifier = 2;
  XCTAssertTrue(layer1 != layer2);
}

- (void)testLayersWithDifferentSublayersAreNotEqual {
  ModelLayer layer1;
  ModelLayer layer2;
  layer1.sublayers = {ModelLayer(3)};
  layer2.sublayers = {ModelLayer(4)};
  XCTAssertTrue(layer1 != layer2);
}

- (void)testLayersWithDifferentMaskedLayersAreNotEqual {
  ModelLayer layer1;
  ModelLayer layer2;
  layer1.maskedLayers = {ModelLayer(3)};
  layer2.maskedLayers = {ModelLayer(4)};
  XCTAssertTrue(layer1 != layer2);
}

- (void)testLayersAreEqual {
  ModelLayer layer1;
  ModelLayer layer2;

  layer1.identifier = 1;
  layer2.identifier = 1;

  layer1.sublayers = {ModelLayer(3)};
  layer2.sublayers = {ModelLayer(3)};

  layer1.maskedLayers = {ModelLayer(4)};
  layer2.maskedLayers = {ModelLayer(4)};

  XCTAssertTrue(layer1 == layer2);
}

@end
