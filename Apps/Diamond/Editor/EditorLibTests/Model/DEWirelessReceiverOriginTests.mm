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

#import <Model/DETypeInfo+factories.h>
#import <Model/DEWirelessReceiverOrigin+GlobalVariables.h>

@interface DEWirelessReceiverOriginTests : XCTestCase

@end

@implementation DEWirelessReceiverOriginTests

- (void)test_IsSelectedRespondsCorrectly
{
  // Create a global wireless receiver origin
  DETypeInfo *globalTypeInfo1 = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin1 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"broadcaster1"
                                               broadcasterPatchTypeInfo:globalTypeInfo1
                                                              container:@"root"];

  // Create a global wireless receiver origin with the same name and a different type
  DETypeInfo *globalTypeInfo2 = [DETypeInfo typeInfoWithType:DEValueType::INTEGER];
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin2 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"broadcaster1"
                                               broadcasterPatchTypeInfo:globalTypeInfo2
                                                              container:@"root"];

  // Create a global wireless receiver origin with the same name and type
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin3 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"broadcaster1"
                                               broadcasterPatchTypeInfo:globalTypeInfo1
                                                              container:@"root"];

  // Create a local wireless receiver origin with same name
  DEWirelessReceiverOrigin *localWirelessReceiverOrigin1 =
    [DEWirelessReceiverOrigin localBroadcasterWithBroadcasterPatchName:@"broadcaster" broadcasterPatchIdentifier:5001];

  // Create another local wireless receiver origin with the same identifier
  DEWirelessReceiverOrigin *localWirelessReceiverOrigin2 =
    [DEWirelessReceiverOrigin localBroadcasterWithBroadcasterPatchName:@"broadcaster" broadcasterPatchIdentifier:5001];

  // Confirm that isSelected returns false for the two global broadcasters with different types
  XCTAssertFalse([globalWirelessReceiverOrigin1 isSelected:globalWirelessReceiverOrigin2]);
  // Confirm that isSelected returns false for the global and local broadcasters
  XCTAssertFalse([globalWirelessReceiverOrigin1 isSelected:localWirelessReceiverOrigin1]);
  // Confirm that the global broadcasters with the same name and type return true
  XCTAssertTrue([globalWirelessReceiverOrigin1 isSelected:globalWirelessReceiverOrigin3]);
  // Confirm that the local broadcasters with the same identifier return true
  XCTAssertTrue([localWirelessReceiverOrigin1 isSelected:localWirelessReceiverOrigin2]);
}

- (void)test_IsValidRespondsCorrectly
{
  // Create a global wireless receiver origin with no name
  DETypeInfo *globalTypeInfo1 = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin1 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@""
                                               broadcasterPatchTypeInfo:globalTypeInfo1
                                                              container:@"root"];

  // Create a global wireless receiver origin with the same name and a different type
  DETypeInfo *globalTypeInfo2 = [DETypeInfo typeInfoWithType:DEValueType::INTEGER];
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin2 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"Untitled"
                                               broadcasterPatchTypeInfo:globalTypeInfo2
                                                              container:@"root"];

  // Create a global wireless receiver origin with the same name and type
  DEWirelessReceiverOrigin *globalWirelessReceiverOrigin3 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"broadcaster1"
                                               broadcasterPatchTypeInfo:globalTypeInfo1
                                                              container:@"root"];

  // Create a local wireless receiver origin with same name
  DEWirelessReceiverOrigin *localWirelessReceiverOrigin1 =
    [DEWirelessReceiverOrigin localBroadcasterWithBroadcasterPatchName:@"broadcaster" broadcasterPatchIdentifier:5001];

  // Create another local wireless receiver origin with the same identifier
  DEWirelessReceiverOrigin *localWirelessReceiverOrigin2 =
    [DEWirelessReceiverOrigin localBroadcasterWithBroadcasterPatchName:@"broadcaster" broadcasterPatchIdentifier:5001];

  // Confirm that isValid returns false for the broadcaster without a name
  XCTAssertFalse([globalWirelessReceiverOrigin1 isValid:globalWirelessReceiverOrigin3]);
  // Confirm that isValid returns true for global broadcasters with names
  XCTAssertTrue([globalWirelessReceiverOrigin3 isValid:localWirelessReceiverOrigin1]);
  // Confirm that the global broadcaster with default name should not be shown
  XCTAssertFalse([globalWirelessReceiverOrigin2 isValid:globalWirelessReceiverOrigin3]);
  // Confirm that the local broadcasters with names should be shown
  XCTAssertTrue([localWirelessReceiverOrigin1 isValid:localWirelessReceiverOrigin2]);
}

@end
