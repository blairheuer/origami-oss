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

#import <ComponentLibraryModel/DESystemSemanticVersionModel+JSON.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>

@interface DESystemSemanticVersionModelTests : XCTestCase

@end

@implementation DESystemSemanticVersionModelTests

#pragma mark - Comparison

- (void)test_versionComparison
{
  auto *v1 = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:20 revision:30];

  // Only revision different
  auto *v2 = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:20 revision:31];
  XCTAssertEqual(
    [v1 compare:v2], NSOrderedAscending, @"10.20.31 should be greater than 10.20.30 because higher revision.");
  XCTAssertEqual(
    [v2 compare:v1], NSOrderedDescending, @"10.20.30 should be less than 10.20.31 because lower revision.");

  // Only minor different
  auto *v3 = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:21 revision:30];
  XCTAssertEqual(
    [v1 compare:v3], NSOrderedAscending, @"10.21.30 should be greater than 10.21.30 because higher minor.");
  XCTAssertEqual([v3 compare:v1], NSOrderedDescending, @"10.20.30 should be less than 10.21.30 because lower minor.");

  // Only major different
  auto *v4 = [[DESystemSemanticVersionModel alloc] initWithMajor:11 minor:20 revision:30];
  XCTAssertEqual(
    [v1 compare:v4], NSOrderedAscending, @"11.20.30 should be greater than 10.20.30 because higher major.");
  XCTAssertEqual([v4 compare:v1], NSOrderedDescending, @"10.20.30 should be less than 11.20.30 because lower major.");

  // Equal
  auto *v5 = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:20 revision:30];
  XCTAssertEqual([v1 compare:v5], NSOrderedSame);
  XCTAssertEqual([v5 compare:v1], NSOrderedSame);

  // Higher minor, but lower revision
  auto *v6 = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:21 revision:29];
  XCTAssertEqual([v1 compare:v6],
                 NSOrderedAscending,
                 @"10.21.29 should be greater than 10.20.30 because higher minor, ignoring revision.");
  XCTAssertEqual([v6 compare:v1],
                 NSOrderedDescending,
                 @"10.20.30 should be less than 10.21.29 because lower minor, ignoring revision.");

  // Higher major, but lower minor
  auto *v7 = [[DESystemSemanticVersionModel alloc] initWithMajor:11 minor:19 revision:30];
  XCTAssertEqual([v1 compare:v7],
                 NSOrderedAscending,
                 @"11.19.30 should be greater than 10.20.30 because higher major, ignoring minor.");
  XCTAssertEqual([v7 compare:v1],
                 NSOrderedDescending,
                 @"10.20.30 should be less than 11.19.30 because lower major, ignoring minor.");
}

#pragma mark - Convenience Initialization

- (void)test_withBuilder
{
  DESystemSemanticVersionModel *version = [[DESystemSemanticVersionModel alloc] initWithMajor:10 minor:20 revision:30];

  version = [version withVersionMajor:11];
  XCTAssertEqual(version.major, 11);
  XCTAssertEqual(version.minor, 20);
  XCTAssertEqual(version.revision, 30);

  version = [version withVersionMinor:45];
  XCTAssertEqual(version.major, 11);
  XCTAssertEqual(version.minor, 45);
  XCTAssertEqual(version.revision, 30);

  version = [version withVersionRevision:353];
  XCTAssertEqual(version.major, 11);
  XCTAssertEqual(version.minor, 45);
  XCTAssertEqual(version.revision, 353);
}

- (void)test_fromVersionWithString
{
  // Empty string
  NSError *e1 = nil;
  DESystemSemanticVersionModel *const v1 = [DESystemSemanticVersionModel fromVersionString:@"" withError:&e1];

  XCTAssertNotNil(e1);
  XCTAssertNil(v1);

  // Invalid components
  NSError *e2 = nil;
  DESystemSemanticVersionModel *const v2 = [DESystemSemanticVersionModel fromVersionString:@"123.45.6.78"
                                                                                 withError:&e2];

  NSError *e3 = nil;
  DESystemSemanticVersionModel *const v3 = [DESystemSemanticVersionModel fromVersionString:@"5.2.4.9.5" withError:&e3];

  NSError *e4 = nil;
  DESystemSemanticVersionModel *const v4 = [DESystemSemanticVersionModel fromVersionString:@"5.2" withError:&e4];

  XCTAssertNotNil(e2);
  XCTAssertNil(v2);
  XCTAssertNotNil(e3);
  XCTAssertNil(v3);
  XCTAssertNotNil(e4);
  XCTAssertNil(v4);

  // Non-numerical values
  NSError *e5 = nil;
  DESystemSemanticVersionModel *const v5 = [DESystemSemanticVersionModel fromVersionString:@"5.WhatIsThisDoingHere?.4"
                                                                                 withError:&e5];

  XCTAssertNotNil(e5);
  XCTAssertNil(v5);

  // Negative numbers
  NSError *e6 = nil;
  DESystemSemanticVersionModel *const v6 = [DESystemSemanticVersionModel fromVersionString:@"-5.2.4" withError:&e6];

  XCTAssertNotNil(e6);
  XCTAssertNil(v6);

  // Valid
  NSError *e7 = nil;
  DESystemSemanticVersionModel *const v7 = [DESystemSemanticVersionModel fromVersionString:@"5.24.950" withError:&e7];

  XCTAssertNil(e7);
  XCTAssertNotNil(v7);
  XCTAssertEqual(v7.major, 5);
  XCTAssertEqual(v7.minor, 24);
  XCTAssertEqual(v7.revision, 950);

  // Not strict
  {
    NSError *error = nil;
    auto *const version = [DESystemSemanticVersionModel fromVersionString:@"" strict:NO withError:&error];
    XCTAssertNotNil(error);
    XCTAssertNil(version);
  }
  {
    NSError *error = nil;
    auto *const version = [DESystemSemanticVersionModel fromVersionString:@"1" strict:NO withError:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(version);
    XCTAssertEqual(version.major, 1);
    XCTAssertEqual(version.minor, 0);
    XCTAssertEqual(version.revision, 0);
  }
  {
    NSError *error = nil;
    auto *const version = [DESystemSemanticVersionModel fromVersionString:@"1.2" strict:NO withError:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(version);
    XCTAssertEqual(version.major, 1);
    XCTAssertEqual(version.minor, 2);
    XCTAssertEqual(version.revision, 0);
  }
  {
    NSError *error = nil;
    auto *const version = [DESystemSemanticVersionModel fromVersionString:@"1.2.3" strict:NO withError:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(version);
    XCTAssertEqual(version.major, 1);
    XCTAssertEqual(version.minor, 2);
    XCTAssertEqual(version.revision, 3);
  }
}

- (void)test_newVersionFromString_withComparison
{
  DESystemSemanticVersionModel *const v1 = [[DESystemSemanticVersionModel alloc] initWithMajor:6 minor:28 revision:21];

  NSString *errorMessage1 = nil;
  DESystemSemanticVersionModel *const v2 = [DESystemSemanticVersionModel newVersionFromString:@"-5.2.4"
                                                                mustBeGreaterOrEqualToVersion:v1
                                                              localizedUserFacingErrorMessage:&errorMessage1];

  XCTAssertNotNil(errorMessage1);
  XCTAssertNil(v2);

  NSString *errorMessage2 = nil;
  DESystemSemanticVersionModel *const v3 = [DESystemSemanticVersionModel newVersionFromString:@"5.2.4.9.5"
                                                                mustBeGreaterOrEqualToVersion:v1
                                                              localizedUserFacingErrorMessage:&errorMessage2];

  XCTAssertNotNil(errorMessage2);
  XCTAssertNil(v3);

  NSString *errorMessage3 = nil;
  DESystemSemanticVersionModel *const v4 = [DESystemSemanticVersionModel newVersionFromString:@"1.31.22"
                                                                mustBeGreaterOrEqualToVersion:v1
                                                              localizedUserFacingErrorMessage:&errorMessage3];

  XCTAssertNotNil(errorMessage3);
  XCTAssertNil(v4);

  NSString *errorMessage4 = nil;
  DESystemSemanticVersionModel *const v5 = [DESystemSemanticVersionModel newVersionFromString:@"52.49.50"
                                                                mustBeGreaterOrEqualToVersion:v1
                                                              localizedUserFacingErrorMessage:&errorMessage4];

  XCTAssertNil(errorMessage4);
  XCTAssertNotNil(v5);

  XCTAssertEqual(v5.major, 52);
  XCTAssertEqual(v5.minor, 49);
  XCTAssertEqual(v5.revision, 50);
}

#pragma mark - JSON

- (void)test_DJSONCompatibile
{
  const NSUInteger major = 1;
  const NSUInteger minor = 2;
  const NSUInteger revision = 3;

  DESystemSemanticVersionModel *const classObj = [[DESystemSemanticVersionModel alloc] initWithMajor:major
                                                                                               minor:minor
                                                                                            revision:revision];
  JSONObj *const jsonObj = @{
    @"major" : @(major),
    @"minor" : @(minor),
    @"revision" : @(revision),
  };

  NSError *fromJSONError = nil;
  XCTAssertEqualObjects(classObj, [DESystemSemanticVersionModel fromJSON:jsonObj withError:&fromJSONError]);
  XCTAssertNil(fromJSONError);

  NSError *toJSONError = nil;
  XCTAssertEqualObjects(jsonObj, [classObj toJSONWithError:&toJSONError]);
  XCTAssertNil(toJSONError);
}

@end
