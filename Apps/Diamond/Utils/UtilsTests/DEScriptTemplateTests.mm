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

#import <Utils/DEScriptTemplate.h>

@interface DEScriptTemplateTests : XCTestCase
@end

@implementation DEScriptTemplateTests

#pragma mark - File Creation

- (void)testScriptFileURL_CreatesJSFileInTemporaryDirectory
{
  NSURL *url = [DEScriptTemplate scriptFileURL];
  XCTAssertNotNil(url, @"scriptFileURL should return a valid URL when the temp directory is writable");

  // Verify the file has a .js extension
  XCTAssertEqualObjects(url.pathExtension, @"js", @"The generated file should have a .js extension");

  // Verify the file exists on disk
  NSString *path = url.path;
  XCTAssertNotNil(path, @"URL path should not be nil");
  BOOL fileExists = [[NSFileManager defaultManager] fileExistsAtPath:(NSString *_Nonnull)path];
  XCTAssertTrue(fileExists, @"The script file should exist on disk at the returned URL");

  // Verify the file is in the temporary directory
  NSString *tempDir = NSTemporaryDirectory();
  XCTAssertTrue([url.path hasPrefix:tempDir],
                @"The script file should be located in the system temporary directory. Got: %@, expected prefix: %@",
                url.path,
                tempDir);

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
}

#pragma mark - Non-Idempotency

- (void)testScriptFileURL_ReturnsUniqueURLsOnEachCall
{
  NSURL *firstURL = [DEScriptTemplate scriptFileURL];
  NSURL *secondURL = [DEScriptTemplate scriptFileURL];

  XCTAssertNotNil(firstURL, @"First URL should not be nil");
  XCTAssertNotNil(secondURL, @"Second URL should not be nil");
  XCTAssertNotEqualObjects(
    firstURL, secondURL, @"Each call should create a unique file with a different UUID-based name");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:firstURL error:nil];
  [[NSFileManager defaultManager] removeItemAtURL:secondURL error:nil];
}

#pragma mark - File Content

- (void)testScriptFileURL_FileContainsValidUTF8Content
{
  NSURL *url = [DEScriptTemplate scriptFileURL];
  XCTAssertNotNil(url, @"URL should not be nil");

  NSError *error = nil;
  NSString *content = [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:&error];
  XCTAssertNil(error, @"Reading the file should not produce an error");
  XCTAssertNotNil(content, @"File content should be readable as UTF-8");
  XCTAssertGreaterThan(content.length, 0u, @"File content should not be empty");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
}

- (void)testScriptFileURL_MultipleFilesHaveIdenticalContent
{
  NSURL *firstURL = [DEScriptTemplate scriptFileURL];
  NSURL *secondURL = [DEScriptTemplate scriptFileURL];

  XCTAssertNotNil(firstURL, @"First URL should not be nil");
  XCTAssertNotNil(secondURL, @"Second URL should not be nil");

  NSString *firstContent = [NSString stringWithContentsOfURL:firstURL encoding:NSUTF8StringEncoding error:nil];
  NSString *secondContent = [NSString stringWithContentsOfURL:secondURL encoding:NSUTF8StringEncoding error:nil];

  XCTAssertEqualObjects(
    firstContent, secondContent, @"All generated script files should contain the same template content");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:firstURL error:nil];
  [[NSFileManager defaultManager] removeItemAtURL:secondURL error:nil];
}

@end
