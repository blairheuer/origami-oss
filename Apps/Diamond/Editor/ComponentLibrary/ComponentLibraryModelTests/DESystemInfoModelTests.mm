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

#import <ComponentLibraryModel/DESystemInfoModel.h>

@interface DESystemInfoModelTests : XCTestCase

@end

@implementation DESystemInfoModelTests

- (void)testCompareVersion
{
  DESystemInfoModel *currentSystem = [[DESystemInfoModel new] modelWithVersion:@""];
  DESystemInfoModel *newSystem = [currentSystem modelWithVersion:@""];

  // Compare Blanks
  XCTAssertEqual([currentSystem compareSystemInfoVersion:newSystem], NSOrderedSame);
  XCTAssertEqual([newSystem compareSystemInfoVersion:currentSystem], NSOrderedSame);

  currentSystem = [currentSystem modelWithVersion:@"1"];

  // Compare "1" vs ""
  XCTAssertEqual([currentSystem compareSystemInfoVersion:newSystem], NSOrderedDescending);
  XCTAssertEqual([newSystem compareSystemInfoVersion:currentSystem], NSOrderedAscending);

  currentSystem = [currentSystem modelWithVersion:@"1.0"];

  // Compare "1.0" vs ""
  XCTAssertEqual([currentSystem compareSystemInfoVersion:newSystem], NSOrderedDescending);
  XCTAssertEqual([newSystem compareSystemInfoVersion:currentSystem], NSOrderedAscending);

  newSystem = [newSystem modelWithVersion:@"2"];

  // Compare "1.0" vs "2"
  XCTAssertEqual([currentSystem compareSystemInfoVersion:newSystem], NSOrderedAscending);
  XCTAssertEqual([newSystem compareSystemInfoVersion:currentSystem], NSOrderedDescending);

  // Compare "1.0" vs "1.2"
  newSystem = [newSystem modelWithVersion:@"1.2"];
  XCTAssertEqual([currentSystem compareSystemInfoVersion:newSystem], NSOrderedAscending);
  XCTAssertEqual([newSystem compareSystemInfoVersion:currentSystem], NSOrderedDescending);
}

- (void)testComponentPrototypePrefix
{
  NSString *const systemID = [NSUUID UUID].UUIDString;
  NSString *const legacySystemID = @"com.facebook.legacySystemID";

  DESystemInfoModel *info = [[DESystemInfoModel new] modelWithSystemID:systemID];
  XCTAssertEqual(info.componentPrototypePrefix, systemID, @"No legacySystemID, so uses systemID.");

  info = [info modelWithLegacySystemID:legacySystemID];
  XCTAssertEqual(info.componentPrototypePrefix, legacySystemID, @"legacySystemID, so uses it.");

  info = [info modelWithLegacySystemID:@""];
  XCTAssertEqual(info.componentPrototypePrefix, systemID, @"Empty legacySystemID, so uses systemID.");

  info = [info modelWithLegacySystemID:legacySystemID];
  XCTAssertEqual(info.componentPrototypePrefix, legacySystemID, @"legacySystemID, so uses it.");

  info = [info modelWithLegacySystemID:nil];
  XCTAssertEqual(info.componentPrototypePrefix, systemID, @"Nil legacySystemID, so uses systemID.");
}

@end
