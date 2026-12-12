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

#import <Common/DBundleDocument.h>
#import <Common/DDocumentInfoModel.h>
#import <Common/DZipDocument.h>

// Meant to work as an iOS or macOS test

@interface DDocumentTests : XCTestCase

@end

@implementation DDocumentTests

+ (NSURL *)testDocumentURL:(NSString *)documentName
{
  return [[NSBundle bundleForClass:self.class] URLForResource:documentName withExtension:nil subdirectory:@"TestDocs"];
}

- (void)checkWriteDiamondBundle:(DDocument *)doc
{
  NSError *error = nil;
  NSURL *unzipHere = [DDocument randomTempURLForWriting];
  BOOL unzipped = [doc writeDiamondBundleToURL:unzipHere error:&error];
  XCTAssert(unzipped);

  // Check for graph file and resource

  NSURL *graphURL = [unzipHere URLByAppendingPathComponent:@"graph"];
  XCTAssert([graphURL checkResourceIsReachableAndReturnError:nil], @"Graph not found");

  NSURL *imageURL = [unzipHere URLByAppendingPathComponent:@"resources/Paste.tiff"];
  XCTAssert([imageURL checkResourceIsReachableAndReturnError:nil], @"Resource not found");
}

- (void)checkDocumentMetadata:(DDocument *)doc
{
  DDocumentInfoModel *info = doc.info;
  XCTAssertNotNil(info, @"Document info missing");
  if (!info) {
    return;
  }

  XCTAssertTrue([info.name isEqualToString:@"Big Dog"]);
  XCTAssertTrue(
    [info.author isEqualToString:@"Restin Peas"], @"Expected author 'Restin Peas' but got '%@'", info.author);
  XCTAssertEqualObjects(@"123.44 beta", info.version);
  XCTAssertEqualObjects(@"It's a square. I don't know. Do you like it?", info.detailedDescription);
  DImage *preview = info.previewImage;
  XCTAssertEqual(preview.size.width, 100.0, @"Preview should be 100x100");
  XCTAssertEqual(preview.size.height, 100.0, @"Preview should be 100x100");
  XCTAssertEqual(info.previewImageSource, DDocumentInfoPreviewImageSourceUser);
}

- (void)checkBasicDocument:(DDocument *)doc
{
  [self checkDocumentMetadata:doc];
  [self checkWriteDiamondBundle:doc];
}

- (void)testOpenDiamondBundle
{
  NSURL *documentURL = [self.class testDocumentURL:@"TestDiamond.diamond"];
  NSError *error;
  DDocument *bundle = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                      fileType:DDiamondBundleDocumentType
                                                         error:&error];
  XCTAssertNotNil(bundle, @"Didn't load bundle: %@", error);

  [self checkBasicDocument:bundle];
}

- (void)testOpenOrigamiDoc
{
  NSURL *documentURL = [self.class testDocumentURL:@"TestGraphInRootOfDoc.origami"];
  NSError *error;
  DDocument *zipDocument = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                           fileType:DOrigamiDocumentType
                                                              error:&error];
  XCTAssertNotNil(zipDocument, @"Didn't load zip: %@", error);

  [self checkBasicDocument:zipDocument];
}

- (void)testOpenZippedDiamond
{
  // This document was created by taking a .diamond file and then zipping it in finder and renaming the path extension
  NSURL *documentURL = [self.class testDocumentURL:@"TestGraphInDiamondDir.origami"];
  NSError *error;
  DDocument *zipDocument = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                           fileType:DOrigamiDocumentType
                                                              error:&error];
  XCTAssertNotNil(zipDocument, @"Didn't load zip: %@", error);

  [self checkBasicDocument:zipDocument];
}

- (void)testOpenZippedDiamondFromDropboxDlEquals1
{
  // This document was created by taking a .diamond file, uploading it to dropbox, then downloading with dl=1
  NSURL *documentURL = [self.class testDocumentURL:@"TestDiamondUploadedToDropbox.diamond.zip"];
  NSError *error;
  // Force zip document here b/c .diamond.zip is not necessarially going to be recognized
  DDocument *zipDocument = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                           fileType:DOrigamiDocumentType
                                                              error:&error];
  XCTAssertNotNil(zipDocument, @"Didn't load zip: %@", error);

  [self checkBasicDocument:zipDocument];
}

- (void)testOpenZippedDiamondFromPixelcloud
{
  // This document was created by taking a .diamond file, uploading it to pixelcloud via share menu in origami studio before .origami diff, then downloading it.
  NSURL *documentURL = [self.class testDocumentURL:@"TestDiamondUploadedToPixelcloudViaSS.diamond.zip"];
  NSError *error;
  // Force zip document here b/c .diamond.zip is not necessarially going to be recognized
  DDocument *zipDocument = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                           fileType:DOrigamiDocumentType
                                                              error:&error];
  XCTAssertNotNil(zipDocument, @"Didn't load zip: %@", error);

  [self checkBasicDocument:zipDocument];
}

- (void)testGeneratedPreviewImageSourceRoundTrips
{
  NSURL *documentURL = [self.class testDocumentURL:@"TestDiamond.diamond"];
  NSError *error;
  DDocument *bundle = [[DDocument alloc] initWithContentsOfURL:documentURL
                                                      fileType:DDiamondBundleDocumentType
                                                         error:&error];
  XCTAssertNotNil(bundle, @"Didn't load bundle: %@", error);

  DDocumentInfoModel *info = [bundle.info modelWithGeneratedPreviewImage:bundle.info.previewImage];
  NSDictionary *serialized = @{DDocumentGraphPath : [NSData data]};

  NSURL *saveURL = [DDocument randomTempURLForWriting];
  DDocument *docForWriting = [[DDocument alloc] initWithSerialized:serialized
                                                          fileType:DDiamondBundleDocumentType
                                                 preferredFilename:saveURL.lastPathComponent
                                                      documentInfo:info
                                                 cacheDirectoryURL:nil
                                                existingDiamondURL:nil
                                                existingOrigamiURL:nil];
  XCTAssertTrue([docForWriting writeToURL:saveURL error:&error], @"Failed to write document: %@", error);

  DDocument *reloaded = [[DDocument alloc] initWithContentsOfURL:saveURL
                                                        fileType:DDiamondBundleDocumentType
                                                           error:&error];
  XCTAssertNotNil(reloaded, @"Didn't reload bundle: %@", error);
  XCTAssertNotNil(reloaded.info.previewImage);
  XCTAssertEqual(reloaded.info.previewImageSource, DDocumentInfoPreviewImageSourceGenerated);

  [[NSFileManager defaultManager] removeItemAtURL:saveURL error:nil];
}

- (void)testPreviewVideoPersistsThroughOrigamiSave
{
  NSError *error;
  NSURL *videoURL =
    [[[DDocument randomTempURLForWriting] URLByDeletingPathExtension] URLByAppendingPathExtension:@"m4v"];
  NSString *previewVideoPath = [DDocumentInfoPreviewVideoPathPrefix stringByAppendingPathExtension:@"m4v"];
  NSData *videoData = [@"preview video" dataUsingEncoding:NSUTF8StringEncoding];
  XCTAssertTrue([videoData writeToURL:videoURL options:0 error:&error], @"Failed to write video fixture: %@", error);

  DDocumentInfoModel *info = [[DDocumentInfoModel defaultInfoModel] modelWithPreviewVideoURL:videoURL];
  NSDictionary *serialized = @{DDocumentGraphPath : [NSData data]};

  NSURL *origamiURL = [[[DDocument randomTempURLForWriting] URLByDeletingPathExtension]
    URLByAppendingPathExtension:DDocumentOrigamiExtension];
  DDocument *docForWriting = [[DDocument alloc] initWithSerialized:serialized
                                                          fileType:DOrigamiDocumentType
                                                 preferredFilename:origamiURL.lastPathComponent
                                                      documentInfo:info
                                                 cacheDirectoryURL:nil
                                                existingDiamondURL:nil
                                                existingOrigamiURL:nil];
  XCTAssertTrue([docForWriting writeToURL:origamiURL error:&error], @"Failed to write origami document: %@", error);

  DDocument *zipDocument = [[DDocument alloc] initWithContentsOfURL:origamiURL
                                                           fileType:DOrigamiDocumentType
                                                              error:&error];
  XCTAssertNotNil(zipDocument, @"Didn't load zip: %@", error);
  XCTAssertEqualObjects(zipDocument.info.previewVideoPath, previewVideoPath);
  XCTAssertNil(zipDocument.info.previewVideoURL);

  NSURL *copyOrigamiURL = [[[DDocument randomTempURLForWriting] URLByDeletingPathExtension]
    URLByAppendingPathExtension:DDocumentOrigamiExtension];
  DDocument *copyForWriting = [[DDocument alloc] initWithSerialized:serialized
                                                           fileType:DOrigamiDocumentType
                                                  preferredFilename:copyOrigamiURL.lastPathComponent
                                                       documentInfo:zipDocument.info
                                                  cacheDirectoryURL:nil
                                                 existingDiamondURL:nil
                                                 existingOrigamiURL:origamiURL];
  XCTAssertTrue(
    [copyForWriting writeToURL:copyOrigamiURL error:&error], @"Failed to preserve video preview: %@", error);

  DDocument *copyZipDocument = [[DDocument alloc] initWithContentsOfURL:copyOrigamiURL
                                                               fileType:DOrigamiDocumentType
                                                                  error:&error];
  XCTAssertNotNil(copyZipDocument, @"Didn't load copied zip: %@", error);

  NSURL *unzipHere = [DDocument randomTempURLForWriting];
  XCTAssertTrue(
    [copyZipDocument writeDiamondBundleToURL:unzipHere error:&error], @"Failed to unzip copied document: %@", error);
  NSURL *previewVideoURL = [unzipHere URLByAppendingPathComponent:previewVideoPath];
  XCTAssertTrue([previewVideoURL checkResourceIsReachableAndReturnError:nil], @"Preview video not found");

  [[NSFileManager defaultManager] removeItemAtURL:videoURL error:nil];
  [[NSFileManager defaultManager] removeItemAtURL:origamiURL error:nil];
  [[NSFileManager defaultManager] removeItemAtURL:copyOrigamiURL error:nil];
  [[NSFileManager defaultManager] removeItemAtURL:unzipHere error:nil];
}

@end
