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

#import <Common/DEOrigamiFileMetadata.h>

@interface DEOrigamiFileMetadataTests : XCTestCase
@end

@implementation DEOrigamiFileMetadataTests

#pragma mark - Helpers

+ (NSURL *)testDocumentURL:(NSString *)documentName
{
  return [[NSBundle bundleForClass:self.class] URLForResource:documentName withExtension:nil subdirectory:@"TestDocs"];
}

/// Creates a temporary .diamond bundle directory with the given graph data.
/// Returns the URL to the bundle. Caller is responsible for cleanup.
+ (NSURL *)createTempDiamondBundleWithGraphData:(nullable NSData *)graphData
{
  NSString *bundleName = [[NSUUID UUID].UUIDString stringByAppendingString:@".diamond"];
  NSString *tempDir = [NSTemporaryDirectory() stringByAppendingPathComponent:bundleName];
  NSFileManager *fm = [NSFileManager defaultManager];
  [fm createDirectoryAtPath:tempDir withIntermediateDirectories:YES attributes:nil error:nil];

  if (graphData) {
    NSString *graphPath = [tempDir stringByAppendingPathComponent:@"graph"];
    [graphData writeToFile:graphPath atomically:YES];
  }

  return [NSURL fileURLWithPath:tempDir isDirectory:YES];
}

#pragma mark - getFileMetadataFromFileURL — Flatbuffer Verification Failures

- (void)testGetMetadata_WhenDiamondBundleWithInvalidFlatbuffer_ReturnsNulloptWithError
{
  // The TestDiamond.diamond test resource has graph data that fails flatbuffer verification.
  // This exercises the VerifyOrigamiFileBuffer failure path.
  NSURL *diamondURL = [self.class testDocumentURL:@"TestDiamond.diamond"];
  XCTAssertNotNil(diamondURL, @"Test resource TestDiamond.diamond must exist");

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(diamondURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt when graph data fails flatbuffer verification");
  XCTAssertNotNil(error, @"Should set error when flatbuffer verification fails");
  XCTAssertEqualObjects(error.domain, DEMetadataOrigamiDomain, @"Error domain should be DEMetadataOrigamiDomain");
  XCTAssertEqual(error.code, DEMetadataNotOrigamiFileError, @"Error code should be DEMetadataNotOrigamiFileError");
}

- (void)testGetMetadata_WhenOrigamiFileRequiringUnzip_ReturnsNulloptWithError
{
  // The TestGraphInRootOfDoc.origami test resource also fails flatbuffer verification.
  // This exercises the .origami unzip path, which differs from the .diamond bundle path.
  NSURL *origamiURL = [self.class testDocumentURL:@"TestGraphInRootOfDoc.origami"];
  XCTAssertNotNil(origamiURL, @"Test resource TestGraphInRootOfDoc.origami must exist");

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(origamiURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt when graph data fails verification");
  XCTAssertNotNil(error, @"Should set error for invalid flatbuffer data");
  XCTAssertEqualObjects(error.domain, DEMetadataOrigamiDomain, @"Error domain should be DEMetadataOrigamiDomain");
}

- (void)testGetMetadata_WhenOrigamiFileWithDiamondDir_ReturnsNulloptWithError
{
  // TestGraphInDiamondDir.origami also has graph data that fails flatbuffer verification.
  NSURL *origamiURL = [self.class testDocumentURL:@"TestGraphInDiamondDir.origami"];
  XCTAssertNotNil(origamiURL, @"Test resource TestGraphInDiamondDir.origami must exist");

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(origamiURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt when graph data fails verification");
  XCTAssertNotNil(error, @"Should set error for invalid flatbuffer data");
}

#pragma mark - getFileMetadataFromFileURL — Error Cases

- (void)testGetMetadata_WhenUnknownFileExtension_ReturnsNulloptWithError
{
  NSURL *unknownURL = [NSURL fileURLWithPath:@"/tmp/fakefile.txt" isDirectory:NO];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(unknownURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt for unknown file extension");
  XCTAssertNotNil(error, @"Should set error for unknown file extension");
}

- (void)testGetMetadata_WhenNonExistentDiamondBundle_ReturnsNulloptWithError
{
  // A .diamond path that doesn't exist on disk should fail when creating NSFileWrapper.
  NSURL *nonExistentURL = [NSURL fileURLWithPath:@"/tmp/nonexistent_test.diamond" isDirectory:YES];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(nonExistentURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt for non-existent .diamond bundle");
  XCTAssertNotNil(error, @"Should set error for non-existent file");
}

- (void)testGetMetadata_WhenInvalidOrigamiZip_ReturnsNulloptWithError
{
  // Create a temp file with .origami extension but invalid (non-zip) content.
  // This exercises the origamiFileURL:error: failure path for corrupt .origami files.
  NSString *tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:@"invalid_metadata_test.origami"];
  [@"not a zip file" writeToFile:tempPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
  NSURL *invalidOrigamiURL = [NSURL fileURLWithPath:tempPath isDirectory:NO];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(invalidOrigamiURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt for invalid .origami file");
  XCTAssertNotNil(error, @"Should set error for invalid .origami content");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtPath:tempPath error:nil];
}

- (void)testGetMetadata_WhenCorruptedGraphData_ReturnsNulloptWithInvalidFileError
{
  // Create a .diamond bundle with corrupted (non-flatbuffer) graph data.
  NSData *corruptData = [@"this is not valid flatbuffer data" dataUsingEncoding:NSUTF8StringEncoding];
  NSURL *bundleURL = [self.class createTempDiamondBundleWithGraphData:corruptData];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(bundleURL, &error);

  XCTAssertFalse(result.has_value(), @"Should return nullopt for corrupted graph data");
  XCTAssertNotNil(error, @"Should set error for corrupted graph data");
  XCTAssertEqualObjects(error.domain, DEMetadataOrigamiDomain, @"Error domain should be DEMetadataOrigamiDomain");
  XCTAssertEqual(error.code, DEMetadataNotOrigamiFileError, @"Error code should be DEMetadataNotOrigamiFileError");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:bundleURL error:nil];
}

- (void)testGetMetadata_WhenBundleHasNoGraphFile_ReturnsMetadataWithDefaults
{
  // Create a .diamond bundle with no "graph" file at all
  NSURL *bundleURL = [self.class createTempDiamondBundleWithGraphData:nil];

  // Add a dummy non-graph file so the bundle is not empty
  NSString *dummyPath = [bundleURL.path stringByAppendingPathComponent:@"info.json"];
  [@"{}" writeToFile:dummyPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(bundleURL, &error);

  // When there's no "graph" file, the function should still succeed but return default metadata
  XCTAssertNil(error, @"No error expected when graph file is missing, got: %@", error);
  XCTAssertTrue(result.has_value(), @"Should return metadata even without graph file");
  if (!result.has_value()) {
    return;
  }

  const auto &metadata = result.value();
  // Default values from the struct initialization
  XCTAssertEqualObjects(metadata.identifier, @"N.A.", @"Identifier should be default 'N.A.' when no graph file");
  XCTAssertEqualObjects(metadata.createdWithAppVersion, @"N.A.", @"createdWithAppVersion should be default 'N.A.'");
  XCTAssertEqualObjects(
    metadata.lastUpdatedWithAppVersion, @"N.A.", @"lastUpdatedWithAppVersion should be default 'N.A.'");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:bundleURL error:nil];
}

- (void)testGetMetadata_WhenEmptyGraphFile_ReturnsNulloptWithError
{
  // Create a .diamond bundle with an empty graph file (0 bytes)
  NSData *emptyData = [NSData data];
  NSURL *bundleURL = [self.class createTempDiamondBundleWithGraphData:emptyData];

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(bundleURL, &error);

  // Empty data should fail flatbuffer verification
  XCTAssertFalse(result.has_value(), @"Should return nullopt for empty graph data");
  XCTAssertNotNil(error, @"Should set error for empty graph data");
  XCTAssertEqualObjects(error.domain, DEMetadataOrigamiDomain, @"Error domain should be DEMetadataOrigamiDomain");

  // Clean up
  [[NSFileManager defaultManager] removeItemAtURL:bundleURL error:nil];
}

#pragma mark - Edge Cases

- (void)testGetMetadata_WhenDropboxZip_ReturnsNulloptWithError
{
  // The .diamond.zip extension is not recognized as origami or diamond format.
  NSURL *dropboxURL = [self.class testDocumentURL:@"TestDiamondUploadedToDropbox.diamond.zip"];
  XCTAssertNotNil(dropboxURL, @"Test resource TestDiamondUploadedToDropbox.diamond.zip must exist");

  NSError *error = nil;
  auto result = diamond::metadata::getFileMetadataFromFileURL(dropboxURL, &error);

  // .diamond.zip has .zip extension which is not recognized as origami/diamond
  XCTAssertFalse(result.has_value(), @"Should return nullopt for .diamond.zip extension");
  XCTAssertNotNil(error, @"Should set error for unrecognized extension");
}

@end
