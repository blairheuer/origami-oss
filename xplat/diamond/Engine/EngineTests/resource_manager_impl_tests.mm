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

#include <diamond/foundation/ImageResource.h>

#include "../Engine/resource/ResourceManager.h"

using namespace diamond::engine;

@interface ResourceManagerTests : XCTestCase

@end

@implementation ResourceManagerTests

- (void)testAddedResourceCanBeFoundByID {
  auto imageResource = std::make_shared<ImageResource>(
      "", nullptr, nullptr, ImageFormat::RAW, 0, 0, 1);
  ResourceManager manager(NULL);
  manager.addResource(111U, imageResource);

  const auto& actualImageResource = manager.getResource(111U);
  XCTAssertEqual(imageResource, actualImageResource);
}

- (void)testFindingNonexistentResourceReturnsNullPointer {
  ResourceManager manager(NULL);
  XCTAssertEqual(manager.getResource(111U), nullptr);
}

- (void)testRemovedResourceIsNotFound {
  auto imageResource = std::make_shared<ImageResource>(
      "", nullptr, nullptr, ImageFormat::RAW, 0, 0, 1);
  ResourceManager manager(NULL);
  manager.addResource(111U, imageResource);

  manager.removeResource(111U);

  XCTAssertEqual(manager.getResource(111U), nullptr);
}

- (void)testIteratingOverResourcesFindsAllResources {
  std::set<std::shared_ptr<const Resource>> expectedResources;
  ResourceManager manager(NULL);
  for (int i = 1; i <= 3; i++) {
    auto imageResource = std::make_shared<const ImageResource>(
        "", nullptr, nullptr, ImageFormat::RAW, 0, 0, 1);
    expectedResources.insert(imageResource);
    manager.addResource(i, imageResource);
  }

  for (auto resource : manager) {
    XCTAssertTrue(
        expectedResources.find(resource.second) != std::end(expectedResources));
  }

  for (auto resource : manager.resources()) {
    XCTAssertTrue(
        expectedResources.find(resource.second) != std::end(expectedResources));
  }
}

static void addFakeImageWithName(
    ResourceManager& manager,
    std::string fileName) {
  static ID resourceID = 1;
  const auto image = std::make_shared<ImageResource>(
      fileName, nullptr, nullptr, ImageFormat::PNG, 10, 10, 1);
  manager.addResource(resourceID++, image);
}

/// Generates a file name like "AAAAAAAA...suffix" that fills NAME_MAX (which is
/// likely 255).
static std::string maxLengthFileNameWithSuffix(std::string suffix) {
  const size_t length = NAME_MAX - suffix.length();
  std::ostringstream os;
  for (size_t i = 0; i < length; i++) {
    os << "A";
  }
  os << suffix;
  return os.str();
}

- (void)testUniqueResourceName {
  ResourceManager manager(NULL);

  std::string fileName;
  std::string result;

  // Returns same file name when does not already exist.
  fileName = "File.png";
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(fileName, result);

  // Returns with " 2" when file already exists and no number appended already.
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual("File 2.png", result);

  // Increments files with numbers.
  fileName = "File 2.png";
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual("File 3.png", result);

  // Increments files with numbers, when rolling over to another digit.
  fileName = "File 9.png";
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual("File 10.png", result);

  // Increments files with numbers, beyond one digit.
  fileName = "File 10.png";
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual("File 11.png", result);

  // Returns same file name when does not already exist with max file name
  // length.
  fileName = maxLengthFileNameWithSuffix(".png");
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(fileName, result);
  XCTAssertTrue(result.length() <= NAME_MAX);

  // Truncates file name if adding number would exceed file name length.
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(maxLengthFileNameWithSuffix(" 2.png"), result);
  XCTAssertTrue(result.length() <= NAME_MAX);

  fileName = maxLengthFileNameWithSuffix(" 2.png");
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(maxLengthFileNameWithSuffix(" 3.png"), result);
  XCTAssertTrue(result.length() <= NAME_MAX);

  fileName = maxLengthFileNameWithSuffix(" 9.png");
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(maxLengthFileNameWithSuffix(" 10.png"), result);
  XCTAssertTrue(result.length() <= NAME_MAX);

  fileName = maxLengthFileNameWithSuffix(" 10.png");
  addFakeImageWithName(manager, fileName);
  result = manager.uniqueResourceName(fileName);
  XCTAssertEqual(maxLengthFileNameWithSuffix(" 11.png"), result);
  XCTAssertTrue(result.length() <= NAME_MAX);
}

@end
