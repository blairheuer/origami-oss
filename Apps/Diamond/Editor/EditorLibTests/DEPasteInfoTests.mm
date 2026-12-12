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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DEPasteInfo.h>
#import <EditorLib/DEPasteJavaScriptPatchInfo.h>
#import <EditorLib/DEPasteSemaphoreInfo.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DEResourceType.h>

// A representative Origami JS patch used to exercise the JS-patch paste branch.
static NSString *const kDEPasteInfoSampleJSPatch =
  @"var patch = new Patch();\n"
  @"patch.inputs = [ new PatchInput(\"Input\", types.NUMBER, 0) ];\n"
  @"patch.outputs = [ new PatchOutput(\"Output\", types.NUMBER) ];\n"
  @"patch.evaluate = function() { patch.outputs[0].value = patch.inputs[0].value; }\n"
  @"return patch;\n";

#pragma mark - Test Class

@interface DEPasteInfoTests : XCTestCase
@end

@implementation DEPasteInfoTests

#pragma mark - pasteInfoFromSemaphoreString:withFocus:

- (void)testPasteInfoFromSemaphoreString_SetsOnlySemaphoreAndFocus
{
  id focus = OCMClassMock([DEEditorFocus class]);
  DEPasteInfo *info = [DEPasteInfo pasteInfoFromSemaphoreString:@"test" withFocus:focus];

  XCTAssertNotNil(info, @"Should create a valid paste info");
  // Semaphore may be nil if the string is not valid semaphore data, but the info object should still be created
  XCTAssertNil(info.patch, @"Patch should be nil when created from semaphore string");
  XCTAssertNil(info.image, @"Image should be nil when created from semaphore string");
  XCTAssertNil(info.layerStyle, @"LayerStyle should be nil when created from semaphore string");
  XCTAssertEqual(info.focus, focus, @"Focus should be set to the provided focus");

  [focus stopMocking];
}

#pragma mark - pasteInfoWithSemaphore: (Mutation)

- (void)testPasteInfoWithSemaphore_CopiesFieldsAndOverwritesSemaphore
{
  // Arrange: create an initial info via pasteInfoFromSemaphoreString
  id focus = OCMClassMock([DEEditorFocus class]);
  DEPasteInfo *original = [DEPasteInfo pasteInfoFromSemaphoreString:@"original" withFocus:focus];

  id newSemaphore = OCMClassMock([DEPasteSemaphoreInfo class]);

  // Act
  DEPasteInfo *mutated = [original pasteInfoWithSemaphore:newSemaphore];

  // Assert
  XCTAssertNotNil(mutated, @"Mutated info should not be nil");
  XCTAssertEqual(mutated.semaphore, newSemaphore, @"Semaphore should be overwritten with the new value");
  XCTAssertEqual(mutated.focus, focus, @"Focus should be copied from original");
  XCTAssertNotEqual(mutated, original, @"Mutation should return a new instance");

  [newSemaphore stopMocking];
  [focus stopMocking];
}

#pragma mark - pasteInfoWithPastedType:originScale:position:usePosition: (Mutation)

- (void)testPasteInfoWithPastedType_SetsMetadataAndCopiesFields
{
  // Arrange
  id focus = OCMClassMock([DEEditorFocus class]);
  DEPasteInfo *original = [DEPasteInfo pasteInfoFromSemaphoreString:@"test" withFocus:focus];

  CGPoint position = CGPointMake(100.0, 200.0);

  // Act
  DEPasteInfo *mutated = [original pasteInfoWithPastedType:DEPasteTypePatch
                                               originScale:2.0
                                                  position:position
                                               usePosition:YES];

  // Assert
  XCTAssertNotNil(mutated, @"Mutated info should not be nil");
  XCTAssertEqual(mutated.pastedType, DEPasteTypePatch, @"Pasted type should be set");
  XCTAssertEqualWithAccuracy(mutated.pastedOriginScale, 2.0, 0.001, @"Origin scale should be set");
  XCTAssertTrue(CGPointEqualToPoint(mutated.pastedPosition, position), @"Position should be set");
  XCTAssertTrue(mutated.pastedUsePosition, @"UsePosition should be YES");
  XCTAssertEqual(mutated.focus, focus, @"Focus should be copied from original");
  XCTAssertEqual(mutated.semaphore, original.semaphore, @"Semaphore should be copied from original");

  [focus stopMocking];
}

#pragma mark - pasteInfoFromPasteboard: (JS patch vs plain text)

- (void)testPasteInfoFromPasteboard_JSPatchText_SetsJSPatchAndSuppressesText
{
  NSPasteboard *pb = [NSPasteboard pasteboardWithUniqueName];
  [pb clearContents];
  [pb setString:kDEPasteInfoSampleJSPatch forType:NSPasteboardTypeString];

  DEPasteInfo *info = [DEPasteInfo pasteInfoFromPasteboard:pb
                                                 withFocus:nil
                                       resourceDestination:[NSURL fileURLWithPath:NSTemporaryDirectory()]];

  XCTAssertNotNil(info.jsPatch, @"JS patch text should populate jsPatch");
  XCTAssertEqualObjects(info.jsPatch.script, kDEPasteInfoSampleJSPatch);
  XCTAssertNil(info.text, @"text should be suppressed when jsPatch claims the pasteboard");
  XCTAssertNil(info.patch);
  XCTAssertNil(info.image);
  XCTAssertNil(info.semaphore);
  XCTAssertNil(info.layerStyle);
  XCTAssertTrue([DEPasteInfo pasteboardContainsJavaScriptPatchData:pb]);

  [pb releaseGlobally];
}

- (void)testPasteInfoFromPasteboard_PlainText_SetsTextNotJSPatch
{
  NSString *text = @"Just some copied text that is not a patch.";
  NSPasteboard *pb = [NSPasteboard pasteboardWithUniqueName];
  [pb clearContents];
  [pb setString:text forType:NSPasteboardTypeString];

  DEPasteInfo *info = [DEPasteInfo pasteInfoFromPasteboard:pb
                                                 withFocus:nil
                                       resourceDestination:[NSURL fileURLWithPath:NSTemporaryDirectory()]];

  XCTAssertNil(info.jsPatch, @"Plain text should not populate jsPatch");
  XCTAssertEqualObjects(info.text, text, @"Plain text should be exposed via -text");
  XCTAssertFalse([DEPasteInfo pasteboardContainsJavaScriptPatchData:pb]);

  [pb releaseGlobally];
}

#pragma mark - validFileExtensionsForMediaPreviewOfType:

- (void)testValidFileExtensions_SupportedTypes_ReturnNonEmptyArrays
{
  // Each supported resource type should return a non-empty array of file extension strings
  NSArray<NSNumber *> *supportedTypes = @[
    @(DEResourceTypeImage),
    @(DEResourceTypeVideo),
    @(DEResourceTypeSound),
    @(DEResourceTypeDataFile),
    @(DEResourceTypeKeyframes),
    @(DEResourceTypeLottieAnimation),
    @(DEResourceTypeModel3D),
  ];

  for (NSNumber *typeNum in supportedTypes) {
    DEResourceType type = (DEResourceType)typeNum.unsignedIntegerValue;
    NSArray<NSString *> *result = [DEPasteInfo validFileExtensionsForMediaPreviewOfType:type];
    XCTAssertNotNil(result, @"Resource type %lu should return a non-nil array", (unsigned long)type);
    XCTAssertGreaterThan(result.count, 0u, @"Resource type %lu should return a non-empty array", (unsigned long)type);
    for (NSString *ext in result) {
      XCTAssertTrue(
        [ext isKindOfClass:[NSString class]], @"Each extension should be a string for type %lu", (unsigned long)type);
    }
  }
}

- (void)testValidFileExtensions_UnsupportedTypes_ReturnNil
{
  // Resource types without valid media preview extensions should return nil
  NSArray<NSNumber *> *unsupportedTypes = @[
    @(DEResourceTypeUnknown),
    @(DEResourceTypeScript),
    @(DEResourceTypeSparkEffect),
  ];

  for (NSNumber *typeNum in unsupportedTypes) {
    DEResourceType type = (DEResourceType)typeNum.unsignedIntegerValue;
    NSArray *result = [DEPasteInfo validFileExtensionsForMediaPreviewOfType:type];
    XCTAssertNil(result, @"Resource type %lu should return nil", (unsigned long)type);
  }
}

#pragma mark - isEqual: / isEqualToPasteInfo:

- (void)testIsEqualToPasteInfo_DifferentFocus_ReturnsNO
{
  id focus = OCMClassMock([DEEditorFocus class]);
  DEPasteInfo *a = [DEPasteInfo pasteInfoFromSemaphoreString:@"test" withFocus:focus];
  DEPasteInfo *b = [DEPasteInfo pasteInfoFromSemaphoreString:@"test" withFocus:nil];

  XCTAssertFalse([a isEqualToPasteInfo:b], @"Paste info with focus should not equal one without focus");

  [focus stopMocking];
}

- (void)testIsEqualToPasteInfo_BothNilFields_ReturnsYES
{
  DEPasteInfo *a = [DEPasteInfo pasteInfoFromSemaphoreString:nil withFocus:nil];
  DEPasteInfo *b = [DEPasteInfo pasteInfoFromSemaphoreString:nil withFocus:nil];
  XCTAssertTrue([a isEqualToPasteInfo:b], @"Two paste infos with all nil fields should be equal");
}

- (void)testIsEqualToPasteInfo_DifferentPastedType_ReturnsNO
{
  DEPasteInfo *a = [DEPasteInfo pasteInfoFromSemaphoreString:nil withFocus:nil];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  XCTAssertFalse([a isEqualToPasteInfo:b], @"Different pasted types should not be equal");
}

- (void)testIsEqualToPasteInfo_DifferentOriginScale_ReturnsNO
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:2.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  XCTAssertFalse([a isEqualToPasteInfo:b], @"Different origin scales should not be equal");
}

- (void)testIsEqualToPasteInfo_DifferentPosition_ReturnsNO
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointMake(10, 20)
                                                                               usePosition:YES];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointMake(30, 40)
                                                                               usePosition:YES];
  XCTAssertFalse([a isEqualToPasteInfo:b], @"Different positions should not be equal");
}

- (void)testIsEqualToPasteInfo_DifferentUsePosition_ReturnsNO
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:YES];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  XCTAssertFalse([a isEqualToPasteInfo:b], @"Different usePosition should not be equal");
}

- (void)testIsEqualToPasteInfo_SameMetadata_ReturnsYES
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.5
                                                                                  position:CGPointMake(10, 20)
                                                                               usePosition:YES];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.5
                                                                                  position:CGPointMake(10, 20)
                                                                               usePosition:YES];
  XCTAssertTrue([a isEqualToPasteInfo:b], @"Same metadata should be equal");
}

- (void)testIsEqualToPasteInfo_NilOther_ReturnsNO
{
  DEPasteInfo *info = [DEPasteInfo pasteInfoFromSemaphoreString:nil withFocus:nil];
  XCTAssertFalse([info isEqualToPasteInfo:nil], @"Should not be equal to nil");
}

#pragma mark - hash

- (void)testHash_EqualObjects_HaveSameHash
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.5
                                                                                  position:CGPointMake(10, 20)
                                                                               usePosition:YES];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.5
                                                                                  position:CGPointMake(10, 20)
                                                                               usePosition:YES];
  XCTAssertEqual(a.hash, b.hash, @"Equal objects should have the same hash");
}

- (void)testHash_DifferentPastedType_ProducesDifferentHash
{
  DEPasteInfo *a = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypePatch
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  DEPasteInfo *b = [[DEPasteInfo pasteInfoFromSemaphoreString:nil
                                                    withFocus:nil] pasteInfoWithPastedType:DEPasteTypeImageBitmap
                                                                               originScale:1.0
                                                                                  position:CGPointZero
                                                                               usePosition:NO];
  XCTAssertNotEqual(a.hash, b.hash, @"Different pasted types should likely produce different hashes");
}

@end
