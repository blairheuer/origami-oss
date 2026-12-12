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

#import <Model/DEFileMetadata.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DEFileMetadataBuilder.h>
#import <Utils/DBuildInfo.h>
#import <diamond/foundation/defs.h>

@interface DEFileMetadataTests : XCTestCase
@end

@implementation DEFileMetadataTests

- (void)test_defaultFileMetadata
{
  const NSTimeInterval currentTime = [NSDate date].timeIntervalSince1970;

  auto *const fm = [DEFileMetadata defaultFileMetadata];
  XCTAssertNotNil(fm.identifier);
  XCTAssertEqual(fm.fileVersion, diamond::engine::OrigamiFileVersionCurrent);
  XCTAssertEqual(fm.compatibilityVersion, diamond::engine::OrigamiFileVersionOldestThatCanOpenThisFile);
  XCTAssertEqualObjects(fm.createdWithAppVersion, DBuildInfo.appVersionString);
  XCTAssertEqualObjects(fm.lastUpdatedWithAppVersion, DBuildInfo.appVersionString);
  XCTAssertGreaterThanOrEqual(fm.createdTime, currentTime);
  XCTAssertNil(fm.previousIdentifier);
}

- (void)test_metadataForDuplicatedFile
{
  const NSTimeInterval currentTime = [NSDate date].timeIntervalSince1970;

  auto *orig = [DEFileMetadata defaultFileMetadata];
  // Make some manual changes to original so that we can check for changes/similarities.
  {
    DEFileMetadataBuilder *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:orig];
    [builder withCreatedTime:(orig.createdTime - 100)];
    NSString *const fakeAppVersion = @"FakeAppVersion v0";
    [builder withCreatedWithAppVersion:fakeAppVersion];
    [builder withLastUpdatedWithAppVersion:fakeAppVersion];
    orig = [builder build];
  }

  auto *const dupe = [orig metadataForDuplicatedFile];

  // Items that should change
  XCTAssertNotEqualObjects(orig.identifier, dupe.identifier);
  XCTAssertNotEqualObjects(orig.lastUpdatedWithAppVersion, dupe.lastUpdatedWithAppVersion);
  XCTAssertEqualObjects(dupe.lastUpdatedWithAppVersion, DBuildInfo.appVersionString);
  XCTAssertNotEqual(orig.createdTime, dupe.createdTime);
  XCTAssertGreaterThanOrEqual(dupe.createdTime, currentTime);
  XCTAssertNotEqualObjects(orig.previousIdentifier, dupe.previousIdentifier);
  XCTAssertEqualObjects(orig.identifier, dupe.previousIdentifier);

  // Items that should not change
  XCTAssertEqual(orig.fileVersion, dupe.fileVersion);
  XCTAssertEqual(orig.compatibilityVersion, dupe.compatibilityVersion);
  XCTAssertEqualObjects(orig.createdWithAppVersion, dupe.createdWithAppVersion);
}

- (void)test_metadataForCreatedFile
{
  const NSTimeInterval currentTime = [NSDate date].timeIntervalSince1970;

  auto *orig = [DEFileMetadata defaultFileMetadata];
  // Make some manual changes to original so that we can check for changes/similarities.
  {
    DEFileMetadataBuilder *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:orig];
    [builder withCreatedTime:(orig.createdTime - 100)];
    NSString *const fakeAppVersion = @"FakeAppVersion v0";
    [builder withCreatedWithAppVersion:fakeAppVersion];
    [builder withLastUpdatedWithAppVersion:fakeAppVersion];
    orig = [builder build];
  }

  auto *const updated = [orig metadataForCreatedFile];

  // Items that should change
  XCTAssertNotEqualObjects(orig.createdWithAppVersion, updated.createdWithAppVersion);
  XCTAssertNotEqualObjects(orig.lastUpdatedWithAppVersion, updated.lastUpdatedWithAppVersion);
  XCTAssertNotEqual(orig.createdTime, updated.createdTime);
  XCTAssertGreaterThanOrEqual(updated.createdTime, currentTime);

  // Items that should not change
  XCTAssertEqualObjects(orig.identifier, updated.identifier);
  XCTAssertEqual(orig.fileVersion, updated.fileVersion);
  XCTAssertEqual(orig.compatibilityVersion, updated.compatibilityVersion);
  XCTAssertEqualObjects(orig.previousIdentifier, updated.previousIdentifier);
}

- (void)test_metadataForUpdatedFile
{
  auto *orig = [DEFileMetadata defaultFileMetadata];
  // Make some manual changes to original so that we can check for changes/similarities.
  {
    DEFileMetadataBuilder *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:orig];
    NSString *const fakeAppVersion = @"FakeAppVersion v0";
    [builder withCreatedWithAppVersion:fakeAppVersion];
    [builder withLastUpdatedWithAppVersion:fakeAppVersion];
    orig = [builder build];
  }

  auto *const updated = [orig metadataForUpdatedFile];

  // Items that should change
  XCTAssertNotEqualObjects(orig.lastUpdatedWithAppVersion, updated.lastUpdatedWithAppVersion);

  // Items that should not change
  XCTAssertEqualObjects(orig.identifier, updated.identifier);
  XCTAssertEqual(orig.fileVersion, updated.fileVersion);
  XCTAssertEqual(orig.compatibilityVersion, updated.compatibilityVersion);
  XCTAssertEqualObjects(orig.createdWithAppVersion, updated.createdWithAppVersion);
  XCTAssertEqualObjects(updated.lastUpdatedWithAppVersion, DBuildInfo.appVersionString);
  XCTAssertEqual(orig.createdTime, updated.createdTime);
  XCTAssertEqualObjects(orig.previousIdentifier, updated.previousIdentifier);
}

- (void)test_metadataWithCurrentCreatedTime
{
  const NSTimeInterval currentTime = [NSDate date].timeIntervalSince1970;

  auto *orig = [DEFileMetadata defaultFileMetadata];
  // Make some manual changes to original so that we can check for change.
  {
    DEFileMetadataBuilder *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:orig];
    [builder withCreatedTime:(orig.createdTime - 100)];
    orig = [builder build];
  }

  auto *const updated = [orig metadataWithCurrentCreatedTime];

  // Items that should change
  XCTAssertNotEqual(orig.createdTime, updated.createdTime);
  XCTAssertGreaterThanOrEqual(updated.createdTime, currentTime);

  // Items that should not change
  XCTAssertEqualObjects(orig.identifier, updated.identifier);
  XCTAssertEqual(orig.fileVersion, updated.fileVersion);
  XCTAssertEqual(orig.compatibilityVersion, updated.compatibilityVersion);
  XCTAssertEqualObjects(orig.createdWithAppVersion, updated.createdWithAppVersion);
  XCTAssertEqualObjects(updated.lastUpdatedWithAppVersion, DBuildInfo.appVersionString);
  XCTAssertEqualObjects(orig.previousIdentifier, updated.previousIdentifier);
}

@end
