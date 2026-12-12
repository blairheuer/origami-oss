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

#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchEditorDataLibraryInfoExample+JSON.h>

@interface DEPatchEditorDataLibraryInfoExampleJSONTests : XCTestCase
@end

@implementation DEPatchEditorDataLibraryInfoExampleJSONTests

#pragma mark - Helpers

/// Returns a valid JSON dictionary with all required and optional fields populated.
static NSDictionary *_validDictionary(void)
{
  return @{
    @"id" : @(42),
    @"name" : @"Example Name",
    @"desc" : @"Example Heading",
    @"file" : @"example.origami",
    @"img" : @"example.png",
    @"video" : @"example.mp4",
    @"poster" : @"poster.png",
    @"cssCover" : @YES,
  };
}

/// Returns a mutable copy of the valid dictionary for selective key removal.
static NSMutableDictionary *_mutableValidDictionary(void)
{
  return [_validDictionary() mutableCopy];
}

#pragma mark - valueWithJSONDictionary:error: — Happy Path

- (void)testValueWithJSONDictionary_WhenAllFieldsPresent_ReturnsPopulatedObject
{
  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result =
    [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:_validDictionary() error:&error];

  XCTAssertNotNil(result, @"Should return a valid object when all fields are present");
  XCTAssertNil(error, @"Should not set error when parsing succeeds");
  XCTAssertEqual(result.identifier, (DEIdentifier)42, @"Identifier should match the 'id' value");
  XCTAssertEqualObjects(result.name, @"Example Name", @"Name should match the 'name' value");
  XCTAssertEqualObjects(result.heading, @"Example Heading", @"Heading should match the 'desc' value");
  XCTAssertEqualObjects(result.file, @"example.origami", @"File should match the 'file' value");
  XCTAssertEqualObjects(result.image, @"example.png", @"Image should match the 'img' value");
  XCTAssertEqualObjects(result.video, @"example.mp4", @"Video should match the 'video' value");
  XCTAssertEqualObjects(result.poster, @"poster.png", @"Poster should match the 'poster' value");
  XCTAssertTrue(result.cssCover, @"cssCover should be YES");
}

- (void)testValueWithJSONDictionary_WhenImageOnlyNoVideo_ReturnsObjectWithNilVideo
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"video"];
  [dict removeObjectForKey:@"poster"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNotNil(result, @"Should succeed when image is present without video");
  XCTAssertNil(error, @"Should not set error");
  XCTAssertEqualObjects(result.image, @"example.png", @"Image should be set");
  XCTAssertNil(result.video, @"Video should be nil");
  XCTAssertNil(result.poster, @"Poster should be nil when video is absent");
}

- (void)testValueWithJSONDictionary_WhenVideoOnlyNoImage_ReturnsObjectWithNilImage
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"img"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNotNil(result, @"Should succeed when video is present without image");
  XCTAssertNil(error, @"Should not set error");
  XCTAssertNil(result.image, @"Image should be nil");
  XCTAssertEqualObjects(result.video, @"example.mp4", @"Video should be set");
}

- (void)testValueWithJSONDictionary_WhenCssCoverKeyMissing_DefaultsToNO
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"cssCover"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNotNil(result, @"Should succeed");
  XCTAssertFalse(result.cssCover, @"cssCover should default to NO when not present");
}

- (void)testValueWithJSONDictionary_WhenIdMissing_GeneratesNewIdentifier
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"id"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNotNil(result, @"Should succeed even without an id");
  XCTAssertNil(error, @"Should not set error");
  XCTAssertTrue(result.identifier != 0, @"Should generate a non-zero identifier via DEIdentifierCreate()");
}

#pragma mark - valueWithJSONDictionary:error: — Error Cases

- (void)testValueWithJSONDictionary_WhenDictionaryIsNonDictionary_ReturnsNilWithError
{
  NSError *error = nil;
  id nonDictionary = @"not a dictionary";
  DEPatchEditorDataLibraryInfoExample *result =
    [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:nonDictionary error:&error];

  XCTAssertNil(result, @"Should return nil for non-dictionary input");
  XCTAssertNotNil(error, @"Should set error for invalid dictionary");
}

- (void)testValueWithJSONDictionary_WhenNameMissing_ReturnsNilWithError
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"name"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNil(result, @"Should return nil when 'name' is missing");
  XCTAssertNotNil(error, @"Should set error when 'name' is missing");
}

- (void)testValueWithJSONDictionary_WhenDescMissing_ReturnsNilWithError
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"desc"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNil(result, @"Should return nil when 'desc' is missing");
  XCTAssertNotNil(error, @"Should set error when 'desc' is missing");
}

- (void)testValueWithJSONDictionary_WhenFileMissing_ReturnsNilWithError
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"file"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNil(result, @"Should return nil when 'file' is missing");
  XCTAssertNotNil(error, @"Should set error when 'file' is missing");
}

- (void)testValueWithJSONDictionary_WhenBothImageAndVideoMissing_ReturnsNilWithError
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"img"];
  [dict removeObjectForKey:@"video"];

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNil(result, @"Should return nil when both 'img' and 'video' are missing");
  XCTAssertNotNil(error, @"Should set error when both media fields are missing");
}

- (void)testValueWithJSONDictionary_WhenPosterPresentWithoutVideo_ReturnsNilWithError
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"video"];
  // Keep poster but remove video — this is an invalid combination

  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:&error];

  XCTAssertNil(result, @"Should return nil when poster is present without video");
  XCTAssertNotNil(error, @"Should set error for poster without video");
}

- (void)testValueWithJSONDictionary_WhenNilErrorPointer_DoesNotCrash
{
  NSMutableDictionary *dict = _mutableValidDictionary();
  [dict removeObjectForKey:@"name"];

  // Passing nil for error pointer should not crash
  DEPatchEditorDataLibraryInfoExample *result = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                       error:nil];

  XCTAssertNil(result, @"Should return nil for invalid input even with nil error pointer");
}

#pragma mark - dictionaryRepresentation — Round-Trip

- (void)testDictionaryRepresentation_WhenAllFieldsSet_ContainsAllKeys
{
  DEPatchEditorDataLibraryInfoExample *example =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:42
                                                               name:@"Example Name"
                                                            heading:@"Example Heading"
                                                              image:@"example.png"
                                                               file:@"example.origami"
                                                              video:@"example.mp4"
                                                             poster:@"poster.png"
                                                           cssCover:YES];

  NSDictionary *dict = [example dictionaryRepresentation];

  XCTAssertEqualObjects(dict[@"id"], @(42), @"Should serialize identifier");
  XCTAssertEqualObjects(dict[@"name"], @"Example Name", @"Should serialize name");
  XCTAssertEqualObjects(dict[@"desc"], @"Example Heading", @"Should serialize heading as 'desc'");
  XCTAssertEqualObjects(dict[@"file"], @"example.origami", @"Should serialize file");
  XCTAssertEqualObjects(dict[@"img"], @"example.png", @"Should serialize image as 'img'");
  XCTAssertEqualObjects(dict[@"video"], @"example.mp4", @"Should serialize video");
  XCTAssertEqualObjects(dict[@"poster"], @"poster.png", @"Should serialize poster");
  XCTAssertEqualObjects(dict[@"cssCover"], @YES, @"Should serialize cssCover as @YES");
}

- (void)testDictionaryRepresentation_WhenOptionalFieldsNil_OmitsThoseKeys
{
  DEPatchEditorDataLibraryInfoExample *example =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:42
                                                               name:@"Name"
                                                            heading:@"Heading"
                                                              image:nil
                                                               file:@"file.origami"
                                                              video:nil
                                                             poster:nil
                                                           cssCover:NO];

  NSDictionary *dict = [example dictionaryRepresentation];

  XCTAssertNil(dict[@"img"], @"Should omit 'img' when image is nil");
  XCTAssertNil(dict[@"video"], @"Should omit 'video' when video is nil");
  XCTAssertNil(dict[@"poster"], @"Should omit 'poster' when poster is nil");
  XCTAssertNil(dict[@"cssCover"], @"Should omit 'cssCover' when it is NO");
  // Required fields should still be present
  XCTAssertNotNil(dict[@"id"], @"Should include 'id'");
  XCTAssertNotNil(dict[@"name"], @"Should include 'name'");
  XCTAssertNotNil(dict[@"desc"], @"Should include 'desc'");
  XCTAssertNotNil(dict[@"file"], @"Should include 'file'");
}

- (void)testRoundTrip_WhenAllFieldsPresent_ProducesEqualObject
{
  DEPatchEditorDataLibraryInfoExample *original =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:100
                                                               name:@"Round Trip"
                                                            heading:@"Test Heading"
                                                              image:@"img.png"
                                                               file:@"test.origami"
                                                              video:@"vid.mp4"
                                                             poster:@"poster.jpg"
                                                           cssCover:YES];

  NSDictionary *dict = [original dictionaryRepresentation];
  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *restored = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                         error:&error];

  XCTAssertNil(error, @"Round-trip should not produce an error");
  XCTAssertEqualObjects(restored, original, @"Round-trip should produce an equal object");
}

- (void)testRoundTrip_WhenOptionalFieldsNil_ProducesEqualObject
{
  DEPatchEditorDataLibraryInfoExample *original =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:200
                                                               name:@"Minimal"
                                                            heading:@"Minimal Heading"
                                                              image:@"img.png"
                                                               file:@"minimal.origami"
                                                              video:nil
                                                             poster:nil
                                                           cssCover:NO];

  NSDictionary *dict = [original dictionaryRepresentation];
  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *restored = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                         error:&error];

  XCTAssertNil(error, @"Round-trip should not produce an error");
  XCTAssertEqualObjects(restored, original, @"Round-trip with nil optionals should produce an equal object");
}

- (void)testRoundTrip_WhenVideoWithoutImage_ProducesEqualObject
{
  DEPatchEditorDataLibraryInfoExample *original =
    [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:300
                                                               name:@"Video Only"
                                                            heading:@"Video Heading"
                                                              image:nil
                                                               file:@"video.origami"
                                                              video:@"clip.mp4"
                                                             poster:@"thumb.jpg"
                                                           cssCover:NO];

  NSDictionary *dict = [original dictionaryRepresentation];
  NSError *error = nil;
  DEPatchEditorDataLibraryInfoExample *restored = [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:dict
                                                                                                         error:&error];

  XCTAssertNil(error, @"Round-trip should not produce an error");
  XCTAssertEqualObjects(restored, original, @"Round-trip with video-only should produce an equal object");
}

@end
