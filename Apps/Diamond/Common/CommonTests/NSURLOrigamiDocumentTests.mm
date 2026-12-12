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

#import <Common/DDocument.h>
#import <Common/NSURL+OrigamiDocument.h>

@interface NSURLOrigamiDocumentTests : XCTestCase
@end

@implementation NSURLOrigamiDocumentTests

#pragma mark - Helpers

+ (NSURL *)testDocumentURL:(NSString *)documentName
{
  return [[NSBundle bundleForClass:self.class] URLForResource:documentName withExtension:nil subdirectory:@"TestDocs"];
}

#pragma mark - origamiFileURL:error: Tests

- (void)testOrigamiFileURL_WhenDiamondBundle_ReturnsSelfAndNotTemporal
{
  // A .diamond URL should return itself without creating a temp copy
  NSURL *diamondURL = [self.class testDocumentURL:@"TestDiamond.diamond"];
  XCTAssertNotNil(diamondURL, @"Test resource TestDiamond.diamond must exist");

  BOOL isTemporal = NO;
  NSError *error = nil;
  NSURL *result = [diamondURL origamiFileURL:&isTemporal error:&error];
  XCTAssertFalse(isTemporal, @"isTemporal should remain NO for .diamond bundles (not unzipped)");

  XCTAssertNil(error, @"No error expected for valid .diamond bundle, got: %@", error);
  XCTAssertNotNil(result, @"Should return a valid URL for .diamond bundle");
  XCTAssertEqualObjects(result, diamondURL, @"Should return the same URL for .diamond bundle");
}

- (void)testOrigamiFileURL_WhenOrigamiFile_ReturnsTemporalURL
{
  // A .origami URL should be unzipped to a temp location
  NSURL *origamiURL = [self.class testDocumentURL:@"TestGraphInRootOfDoc.origami"];
  XCTAssertNotNil(origamiURL, @"Test resource TestGraphInRootOfDoc.origami must exist");

  BOOL isTemporal = NO;
  NSError *error = nil;
  NSURL *result = [origamiURL origamiFileURL:&isTemporal error:&error];

  XCTAssertNil(error, @"No error expected for valid .origami file, got: %@", error);
  XCTAssertNotNil(result, @"Should return a valid URL after unzipping .origami file");
  XCTAssertTrue(isTemporal, @"isTemporal should be YES for .origami files that are unzipped");
  XCTAssertFalse([result isEqual:origamiURL], @"Returned URL should differ from the original .origami URL");
}

- (void)testOrigamiFileURL_WhenUnknownExtension_ReturnsNilWithError
{
  // A URL with an unrecognized extension should return nil and set an error
  NSURL *unknownURL = [NSURL fileURLWithPath:@"/tmp/fakefile.txt" isDirectory:NO];

  BOOL isTemporal = NO;
  NSError *error = nil;
  NSURL *result = [unknownURL origamiFileURL:&isTemporal error:&error];

  XCTAssertNil(result, @"Should return nil for unknown file extension");
  XCTAssertNotNil(error, @"Should set error for unknown file extension");
  XCTAssertEqualObjects(error.domain, @"com.facebook.origami.file", @"Error domain should be origami file domain");
  XCTAssertEqual(error.code, 1, @"Error code should be kDEOrigamiErrorInvalidFile (1)");
}

- (void)testOrigamiFileURL_WhenOrigamiFileInvalid_ReturnsNil
{
  // Create a temp file with .origami extension but invalid content
  NSString *tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:@"invalid_test.origami"];
  [@"not a zip file" writeToFile:tempPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
  NSURL *invalidOrigamiURL = [NSURL fileURLWithPath:tempPath isDirectory:NO];

  BOOL isTemporal = NO;
  NSError *error = nil;
  NSURL *result = [invalidOrigamiURL origamiFileURL:&isTemporal error:&error];

  XCTAssertNil(result, @"Should return nil when .origami file cannot be loaded as zip");
  XCTAssertNotNil(error, @"Should set error when .origami file content is invalid");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtPath:tempPath error:nil];
}

- (void)testOrigamiFileURL_WhenOrigamiFileWithDiamondDir_ReturnsTemporalURL
{
  // Test with a .origami file that contains a .diamond directory structure
  NSURL *origamiURL = [self.class testDocumentURL:@"TestGraphInDiamondDir.origami"];
  XCTAssertNotNil(origamiURL, @"Test resource TestGraphInDiamondDir.origami must exist");

  BOOL isTemporal = NO;
  NSError *error = nil;
  NSURL *result = [origamiURL origamiFileURL:&isTemporal error:&error];

  XCTAssertNil(error, @"No error expected for valid .origami file, got: %@", error);
  XCTAssertNotNil(result, @"Should return a valid URL after unzipping");
  XCTAssertTrue(isTemporal, @"isTemporal should be YES for unzipped .origami files");
}

- (void)testOrigamiFileURL_WhenNilErrorPointer_DoesNotCrashForUnknownExtension
{
  // Passing nil for the error pointer should not crash
  NSURL *unknownURL = [NSURL fileURLWithPath:@"/tmp/fakefile.pdf" isDirectory:NO];

  BOOL isTemporal = NO;
  NSURL *result = [unknownURL origamiFileURL:&isTemporal error:nil];

  XCTAssertNil(result, @"Should return nil for unknown file extension even with nil error pointer");
}

#pragma mark - serializedGraphFromOrigamiURL: Tests

- (void)testSerializedGraph_WhenCorruptedGraphData_ReturnsEmptyVectorWithError
{
  // Create a .diamond bundle directory with corrupted (non-flatbuffer) graph data
  NSString *tempDir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"CorruptTest.diamond"];
  NSFileManager *fm = [NSFileManager defaultManager];
  [fm createDirectoryAtPath:tempDir withIntermediateDirectories:YES attributes:nil error:nil];

  NSString *graphPath = [tempDir stringByAppendingPathComponent:@"graph"];
  [@"this is not valid flatbuffer data" writeToFile:graphPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

  NSURL *corruptBundleURL = [NSURL fileURLWithPath:tempDir isDirectory:YES];

  NSError *error = nil;
  auto serializedGraph = [corruptBundleURL serializedGraphFromOrigamiURL:&error];

  XCTAssertTrue(serializedGraph.empty(), @"Should return empty vector for corrupted graph data");
  XCTAssertNotNil(error, @"Should set error for corrupted graph data");
  XCTAssertEqualObjects(error.domain, @"com.facebook.origami.file", @"Error domain should be origami file domain");

  // Clean up
  [fm removeItemAtPath:tempDir error:nil];
}

@end
