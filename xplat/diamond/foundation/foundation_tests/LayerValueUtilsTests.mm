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

#import <diamond/foundation/LayerValueUtils.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/value.h>
#import <folly/container/F14Set.h>

using namespace diamond::engine;

@interface LayerValueUtilsTests : XCTestCase
@end

@implementation LayerValueUtilsTests

- (void)test_patchIDForLayerValue {
  const PatchID aLayerID = 12345;
  const PatchIndexPath aLayerPatchIndexPath = PatchIndexPath(aLayerID, 0);

  {
    // Layer is an identifier
    const Value value = Value(Unstructured(aLayerID));
    const PatchID expectedLayerID = aLayerID;
    const PatchID actualLayerID = patchIDForLayerValue(value);
    XCTAssertEqual(
        expectedLayerID,
        actualLayerID,
        @"Value with layer id does not return proper layer id.");
  }

  {
    // Layer is an identifier
    const Value value = Value(aLayerPatchIndexPath);
    const PatchID expectedLayerID = aLayerID;
    const PatchID actualLayerID = patchIDForLayerValue(value);
    XCTAssertEqual(
        expectedLayerID,
        actualLayerID,
        @"Value with PatchIndexPath does not return proper layer id.");
  }
}

- (void)test_patchIndexPathForLayerValue {
  const PatchID aContainerID = 12345;
  const PatchID aLayerID = 23456;
  const PatchID bLayerID = 34567;
  const PatchID cLayerID = 45678;
  const PatchIndexPath containerPatchIndexPath =
      PatchIndexPath(aContainerID, 0);
  const folly::F14FastSet<PatchID> containerRootLayerIDs = {bLayerID, cLayerID};

  {
    // Layer is not a container root layer id
    const Value value = Value(Unstructured(aLayerID));
    const PatchIndexPath expectedPatchIndexPath =
        containerPatchIndexPath.child(aLayerID, LoopIndexAny);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true // container is loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should be a child of the container PatchIndexPath");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false // container is not loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should be a child of the container PatchIndexPath");
    }
  }

  {
    // Layer is a container root layer id
    const Value value = Value(Unstructured(bLayerID));
    // NOTE: This case has a different expected value based on whether the
    // container is loopable!
    {
      // Container Loopable
      const PatchIndexPath& expectedPatchIndexPath = containerPatchIndexPath;
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true // container is loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should be the container PatchIndexPath");
    }
    {
      // Container Not Loopable
      const PatchIndexPath& expectedPatchIndexPath =
          containerPatchIndexPath.withLastLoopIndex(LoopIndexAny);
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false // container is not loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should be the container PatchIndexPath with LoopIndexAny");
    }
  }

  {
    // Value is already PatchIndexPath, not a container root layer id
    const PatchIndexPath expectedPatchIndexPath =
        emptyPatchIndexPath().child(aLayerID, 1).child(aLayerID, 2);
    const Value value = Value(expectedPatchIndexPath);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true // container is loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false // container is not loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value");
    }
  }

  {
    // Value is already PatchIndexPath which is a container root layer id
    const LoopIndex customLoopIndex = 2;
    const LoopIndex specifiedLoopIndex = 4;
    const Value value =
        Value(containerPatchIndexPath.child(bLayerID, customLoopIndex));
    const PatchIndexPath expectedPatchIndexPath =
        containerPatchIndexPath.child(bLayerID, customLoopIndex);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true, // container is loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value, specifiedLoopIndex ignored for customLoopIndex");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false, // container is not loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value, specifiedLoopIndex used as container is not loopable");
    }
  }

  {
    // Value is already PatchIndexPath with LoopIndexAny specified.
    const LoopIndex specifiedLoopIndex = 4;
    const Value value = Value(PatchIndexPath(aLayerID, LoopIndexAny));
    const PatchIndexPath expectedPatchIndexPath =
        PatchIndexPath(aLayerID, specifiedLoopIndex);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true, // container is loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be path in Value with specifiedLoopIndex.");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false, // container is not loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be path in Value with specifiedLoopIndex.");
    }
  }

  {
    // Value is already PatchIndexPath with custom loop index specified.
    const LoopIndex customLoopIndex = 2;
    const LoopIndex specifiedLoopIndex = 4;
    const Value value = Value(PatchIndexPath(aLayerID, customLoopIndex));
    const PatchIndexPath expectedPatchIndexPath =
        PatchIndexPath(aLayerID, customLoopIndex);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true, // container is loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be path in Value with customLoopIndex.");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false, // container is not loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be path in Value with customLoopIndex.");
    }
  }

  {
    // Value is already PatchIndexPath which is a container root layer id but
    // does not have loop index set
    const Value value =
        Value(containerPatchIndexPath.child(bLayerID, LoopIndexAny));
    const LoopIndex specifiedLoopIndex = 4;
    const PatchIndexPath expectedPatchIndexPath =
        containerPatchIndexPath.child(bLayerID, specifiedLoopIndex);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true, // container is loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value, specifiedLoopIndex used despite being container root layer id");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false, // container is not loopable
          specifiedLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be what is set in the Value, specifiedLoopIndex used despite being container root layer id");
    }
  }

  {
    // Invalid identifier should return an empty path
    const Value value = Value(Unstructured((ID)0));
    const PatchIndexPath expectedPatchIndexPath = emptyPatchIndexPath();
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true // container is loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be empty");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false // container is not loopable
      );
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndex should be empty");
    }
  }

  {
    // Specifies custom loop index which should be on result
    const Value value = Value(Unstructured(aLayerID));
    const LoopIndex customLoopIndex = 7;
    const PatchIndexPath expectedPatchIndexPath =
        containerPatchIndexPath.child(aLayerID, customLoopIndex);
    {
      // Container Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          true, // container is loopable
          customLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should have custom loop index");
    }
    {
      // Container Not Loopable
      const PatchIndexPath actualPatchIndexPath = patchIndexPathForLayerValue(
          value,
          containerPatchIndexPath,
          containerRootLayerIDs,
          false, // container is not loopable
          customLoopIndex);
      XCTAssertEqual(
          expectedPatchIndexPath,
          actualPatchIndexPath,
          @"Layer PatchIndexPath should have custom loop index");
    }
  }
}

@end
