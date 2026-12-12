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

#import <diamond/foundation/ComponentReference.h>
#import <diamond/foundation/graph.h>

using namespace diamond::engine;

@interface PatchTest : XCTestCase
@end

@implementation PatchTest

- (void)testSubpatchAssignment {
  Patch p = {.subpatches = {{.name = "subpatch"}}};

  // If this test is crashing, you probably made Patch::subpatches get
  // destroyed before another property of Patch. This test case is
  // precisely why that's a bad idea. See also the blame rev for this
  // comment.
  p = p.subpatches[0];
}

- (void)testComponentReference {
  const auto mainUUID = ComponentReference::MainUUID::generate();
  const auto sourceUUID = ComponentReference::SourceUUID::generate();
  const auto versionUUID = ComponentReference::VersionUUID::generate();
  const auto legacyPrototype = "foo.bar";

  const auto componentReference =
      ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);

  const Patch p = {
      .componentReference = componentReference,
  };

  XCTAssertEqual(p.componentReference, componentReference);
  XCTAssertEqual(p.componentReference.mainUUID(), mainUUID);
  XCTAssertEqual(p.componentReference.sourceUUID(), sourceUUID);
  XCTAssertEqual(p.componentReference.versionUUID(), versionUUID);
  XCTAssertEqual(p.componentReference.legacyPrototype(), legacyPrototype);
}

@end
