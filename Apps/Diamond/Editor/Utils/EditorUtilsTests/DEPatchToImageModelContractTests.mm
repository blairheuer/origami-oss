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

#import <EditorUtils/DEPatchToImage.h>
#import <EditorUtils/DEPatchToImagesPerContainer.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEPatchToImageModelContractTests : XCTestCase
@end

@implementation DEPatchToImageModelContractTests

- (DEPatchToImage *)patchToImage
{
  id layer = @"layer";
  id resource = @"resource";
  return [[DEPatchToImage alloc] initWithLayer:layer resource:resource];
}

- (void)testPatchToImageContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self patchToImage];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchToImage.class, factory, @{
    @"layer" : @"other-layer",
    @"resource" : @"other-resource",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchToImagesPerContainerContractCoversEveryProperty
{
  id container = @"container";
  DEModelFactory factory = ^{
    return [[DEPatchToImagesPerContainer alloc] initWithContainer:container layerToImages:@[ [self patchToImage] ]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchToImagesPerContainer.class, factory, @{
    @"container" : @"other-container",
    @"layerToImages" : @[ [self patchToImage], [self patchToImage] ],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
