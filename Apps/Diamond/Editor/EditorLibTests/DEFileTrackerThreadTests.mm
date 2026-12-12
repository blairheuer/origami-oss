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

#import <EditorLib/DEFileTrackerInfo.h>
#import <EditorLib/DEFileTrackerThread.h>

// Expose private methods for testing
@interface DEFileTrackerThread (Testing)

- (void)addInfo:(DEFileTrackerInfo *)info;
- (void)removeInfo:(DEFileTrackerInfo *)info;
- (NSArray *)infosForPath:(NSString *)path;

@end

#pragma mark - Test Class

@interface DEFileTrackerThreadTests : XCTestCase
@end

@implementation DEFileTrackerThreadTests {
  DEFileTrackerThread *_thread;
  NSString *_tempDirectory;
}

- (void)setUp
{
  [super setUp];
  _thread = [[DEFileTrackerThread alloc] init];

  // Create a temporary directory for test files
  _tempDirectory = [NSTemporaryDirectory() stringByAppendingPathComponent:[[NSUUID UUID] UUIDString]];
  [[NSFileManager defaultManager] createDirectoryAtPath:_tempDirectory
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
}

- (void)tearDown
{
  // Clean up temp directory
  [[NSFileManager defaultManager] removeItemAtPath:_tempDirectory error:nil];
  _thread = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (NSURL *)createTempFileWithName:(NSString *)name
{
  NSString *filePath = [_tempDirectory stringByAppendingPathComponent:name];
  [[NSFileManager defaultManager] createFileAtPath:filePath contents:nil attributes:nil];
  return [NSURL fileURLWithPath:filePath isDirectory:NO];
}

- (DEFileTrackerInfo *)infoWithFileURL:(NSURL *)fileURL resourceID:(DEIdentifier)resourceID
{
  return [[DEFileTrackerInfo alloc] initWithFileURL:fileURL
                                         resourceID:resourceID
                                           callback:^(NSURL *url) {
                                           }];
}

#pragma mark - addInfo / removeInfo / infosForPath Tests

- (void)testAddInfo_AddsInfoForPath
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  [_thread addInfo:info];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 1u, @"Should have one info after adding");
  XCTAssertEqualObjects(infos.firstObject, info, @"Retrieved info should match added info");
}

- (void)testAddInfo_MultipleInfosForSamePath
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL resourceID:2];

  [_thread addInfo:info1];
  [_thread addInfo:info2];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 2u, @"Should have two infos for the same path with different resource IDs");
}

- (void)testAddInfo_SameResourceIDOverwritesPrevious
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  __block NSInteger callbackValue = 0;
  DEFileTrackerInfo *info1 = [[DEFileTrackerInfo alloc] initWithFileURL:fileURL
                                                             resourceID:1
                                                               callback:^(NSURL *url) {
                                                                 callbackValue = 1;
                                                               }];
  DEFileTrackerInfo *info2 = [[DEFileTrackerInfo alloc] initWithFileURL:fileURL
                                                             resourceID:1
                                                               callback:^(NSURL *url) {
                                                                 callbackValue = 2;
                                                               }];

  [_thread addInfo:info1];
  [_thread addInfo:info2];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 1u, @"Same resourceID should overwrite the previous info");
  DEFileTrackerInfo *retrievedInfo = infos.firstObject;
  retrievedInfo.callback(fileURL);
  XCTAssertEqual(callbackValue, 2, @"The second info's callback should be the one stored");
}

- (void)testAddInfo_DifferentPathsAreIndependent
{
  NSURL *fileURL1 = [NSURL fileURLWithPath:@"/tmp/file1.txt" isDirectory:NO];
  NSURL *fileURL2 = [NSURL fileURLWithPath:@"/tmp/file2.txt" isDirectory:NO];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL1 resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL2 resourceID:2];

  [_thread addInfo:info1];
  [_thread addInfo:info2];

  NSString *path1 = [fileURL1.path stringByStandardizingPath];
  NSString *path2 = [fileURL2.path stringByStandardizingPath];
  NSArray *infos1 = [_thread infosForPath:path1];
  NSArray *infos2 = [_thread infosForPath:path2];
  XCTAssertEqual(infos1.count, 1u, @"Path 1 should have one info");
  XCTAssertEqual(infos2.count, 1u, @"Path 2 should have one info");
  XCTAssertEqualObjects(infos1.firstObject, info1, @"Path 1 should contain info1");
  XCTAssertEqualObjects(infos2.firstObject, info2, @"Path 2 should contain info2");
}

- (void)testRemoveInfo_RemovesExistingInfo
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  [_thread addInfo:info];
  [_thread removeInfo:info];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 0u, @"Info should be removed after removeInfo");
}

- (void)testRemoveInfo_OnlyRemovesMatchingResourceID
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL resourceID:2];

  [_thread addInfo:info1];
  [_thread addInfo:info2];
  [_thread removeInfo:info1];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 1u, @"Only the matching resourceID should be removed");
  XCTAssertEqualObjects(infos.firstObject, info2, @"info2 should remain after removing info1");
}

- (void)testRemoveInfo_NoOpWhenInfoNotPresent
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  // Removing info that was never added should leave state unchanged
  [_thread removeInfo:info];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertNil(infos, @"Internal state should remain unchanged after removing non-existent info");
}

#pragma mark - infosForPath Tests

- (void)testInfosForPath_ReturnsNilForUnknownPath
{
  NSArray *infos = [_thread infosForPath:@"/nonexistent/path"];
  XCTAssertNil(infos, @"Should return nil for a path with no tracked infos");
}

- (void)testInfosForPath_ReturnsAllInfosForPath
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/testfile.txt" isDirectory:NO];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL resourceID:2];
  DEFileTrackerInfo *info3 = [self infoWithFileURL:fileURL resourceID:3];

  [_thread addInfo:info1];
  [_thread addInfo:info2];
  [_thread addInfo:info3];

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 3u, @"Should return all three infos for the path");
}

#pragma mark - startTracking Tests

- (void)testStartTracking_WithNonExistentFile_SkipsTrackingEntirely
{
  NSURL *nonExistentURL = [NSURL fileURLWithPath:@"/nonexistent/path/to/file.txt" isDirectory:NO];
  DEFileTrackerInfo *info = [self infoWithFileURL:nonExistentURL resourceID:1];

  [_thread startTracking:info];

  CFIndex streamCount = CFDictionaryGetCount(_thread.streams);
  XCTAssertEqual(streamCount, 0, @"Should not create a stream for a non-existent file");

  NSString *standardizedPath = [nonExistentURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertNil(infos, @"Should not add info for a non-existent file");
}

- (void)testStartTracking_WithExistingFile_CreatesStreamAndAddsInfo
{
  NSURL *fileURL = [self createTempFileWithName:@"tracked.txt"];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  [_thread startTracking:info];

  CFIndex streamCount = CFDictionaryGetCount(_thread.streams);
  XCTAssertEqual(streamCount, 1, @"Should create a stream for an existing file");

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 1u, @"Should add info for an existing file");
  XCTAssertEqualObjects(infos.firstObject, info, @"Retrieved info should match the tracked info");

  // Clean up
  [_thread stopTracking:info];
}

- (void)testStartTracking_MultipleFiles_CreatesMultipleStreams
{
  NSURL *fileURL1 = [self createTempFileWithName:@"file1.txt"];
  NSURL *fileURL2 = [self createTempFileWithName:@"file2.txt"];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL1 resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL2 resourceID:2];

  [_thread startTracking:info1];
  [_thread startTracking:info2];

  CFIndex streamCount = CFDictionaryGetCount(_thread.streams);
  XCTAssertEqual(streamCount, 2, @"Should create separate streams for each tracked file");

  // Clean up
  [_thread stopTracking:info1];
  [_thread stopTracking:info2];
}

#pragma mark - stopTracking Tests

- (void)testStopTracking_RemovesStreamAndInfo
{
  NSURL *fileURL = [self createTempFileWithName:@"tracked.txt"];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  [_thread startTracking:info];
  XCTAssertEqual(CFDictionaryGetCount(_thread.streams), 1, @"Stream should exist after startTracking");

  [_thread stopTracking:info];
  XCTAssertEqual(CFDictionaryGetCount(_thread.streams), 0, @"Stream should be removed after stopTracking");

  NSString *standardizedPath = [fileURL.path stringByStandardizingPath];
  NSArray *infos = [_thread infosForPath:standardizedPath];
  XCTAssertEqual(infos.count, 0u, @"Info should be removed after stopTracking");
}

- (void)testStopTracking_WithNoMatchingStream_LeavesStateUnchanged
{
  NSURL *fileURL = [NSURL fileURLWithPath:@"/tmp/never_tracked.txt" isDirectory:NO];
  DEFileTrackerInfo *info = [self infoWithFileURL:fileURL resourceID:1];

  [_thread stopTracking:info];

  XCTAssertEqual(
    CFDictionaryGetCount(_thread.streams), 0, @"Streams should remain empty after stopping a never-tracked file");
}

- (void)testStopTracking_OnlyRemovesTargetStream
{
  NSURL *fileURL1 = [self createTempFileWithName:@"file1.txt"];
  NSURL *fileURL2 = [self createTempFileWithName:@"file2.txt"];
  DEFileTrackerInfo *info1 = [self infoWithFileURL:fileURL1 resourceID:1];
  DEFileTrackerInfo *info2 = [self infoWithFileURL:fileURL2 resourceID:2];

  [_thread startTracking:info1];
  [_thread startTracking:info2];
  XCTAssertEqual(CFDictionaryGetCount(_thread.streams), 2, @"Should have two streams");

  [_thread stopTracking:info1];
  XCTAssertEqual(CFDictionaryGetCount(_thread.streams), 1, @"Should have one stream remaining after stopping one");

  // Clean up
  [_thread stopTracking:info2];
}

@end
