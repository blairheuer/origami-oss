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

#import <AppKit/AppKit.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPatches.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

namespace {
NSString *const kShaderSource = @"half4 main(float2 fragCoord) {\n  return half4(1, 0, 0, 1);\n}\n";
} // namespace

@interface DEMCPResourceTests : DERealBuiltinTestCase
@end

@implementation DEMCPResourceTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
  NSURL *_files;
}

- (void)setUp
{
  [super setUp];
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:DTComposition(1).child(DTRectangle(4100))
                                                   test:self
                                                  error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  // The test editor keeps resources nowhere (/dev/null) by default.
  NSURL *const resources =
    [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
  [NSFileManager.defaultManager createDirectoryAtURL:resources
                         withIntermediateDirectories:YES
                                          attributes:nil
                                               error:nil];
  _modelController.resourceManager.cacheDirectoryURL = resources;
  _files = [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString
                                                                           isDirectory:YES];
  [NSFileManager.defaultManager createDirectoryAtURL:_files withIntermediateDirectories:YES attributes:nil error:nil];
}

/// A 40×20 PNG.
- (NSString *)_imagePath
{
  NSBitmapImageRep *const bitmap = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nullptr
                                                                           pixelsWide:40
                                                                           pixelsHigh:20
                                                                        bitsPerSample:8
                                                                      samplesPerPixel:4
                                                                             hasAlpha:YES
                                                                             isPlanar:NO
                                                                       colorSpaceName:NSDeviceRGBColorSpace
                                                                          bytesPerRow:0
                                                                         bitsPerPixel:0];
  NSString *const path = [_files URLByAppendingPathComponent:@"Avatar.png"].path;
  [[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:path atomically:YES];
  return path;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{@"revision" : @(_modelController.revision), @"operations" : operations}
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:30];
  return answer;
}

/// The top-level layers as read shows them, by id.
- (NSDictionary<NSString *, NSDictionary<NSString *, id> *> *)_readLayers
{
  DERoot *const root = _modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [_modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[_modelController compactIdentifierRegistryForResources]
                                          resourceManager:_modelController.resourceManager];
  NSArray<NSDictionary<NSString *, id> *> *const layers =
    [[DEMCPContainerReader alloc] initWithContainer:root
                                   staticPortValues:_modelController.portValuesManager.staticPortValues
                                 identifierRegistry:registry
                                       valueEncoder:encoder
                                  commentMembership:[_modelController commentMembershipForContainer:root]
                               typeVarianceResolver:nil]
      .layers;
  return [layers indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *layer) {
    return layer[@"id"];
  }];
}

- (void)test_addResource_addsTheLayerThatShowsIt_asDroppingTheFile
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"addResource", @"path" : [self _imagePath], @"as" : @"avatar", @"parent" : [NSNull null], @"index" : @0},
    @{@"op" : @"set", @"id" : @"$avatar", @"inputs" : @ {@"Opacity" : @0.5}},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSDictionary<NSString *, id> *const layer = [self _readLayers][DESafeString(result[@"created"][@"avatar"]) ?: @""];
  XCTAssertEqualObjects(layer[@"prototype"], DEPatchPrototypeImageLayer);
  XCTAssertEqualObjects(layer[@"name"], @"Avatar");
  NSDictionary<NSString *, id> *const image = DESafeDictionary(layer[@"inputs"][@"Image"]);
  XCTAssertTrue([DESafeString(image[@"resource"]) hasPrefix:@"r"], @"%@", layer);
  XCTAssertEqualObjects(image[@"name"], @"Avatar.png");
  // Sized as dropping the file sizes it: Origami takes a dropped image as @2x, so 40×20 pixels are 20×10 points.
  XCTAssertEqualObjects(layer[@"inputs"][@"Size"], (@{@"W" : @20, @"H" : @10}));
  XCTAssertEqualObjects(layer[@"inputs"][@"Opacity"], @0.5);

  [_modelController.undoManager undo];
  XCTAssertEqual([self _readLayers].count, 1u);
}

- (void)test_addResource_isUsedAsAValue_byItsName
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"photo",
      @"prototype" : DEPatchPrototypeImageLayer,
      @"parent" : [NSNull null],
      @"index" : @0
    },
    @{@"op" : @"addResource", @"path" : [self _imagePath], @"as" : @"avatar"},
    @{@"op" : @"set", @"id" : @"$photo", @"inputs" : @ {@"Image" : @ {@"resource" : @"$avatar"}}},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSDictionary<NSString *, id> *const photo = [self _readLayers][DESafeString(result[@"created"][@"photo"]) ?: @""];
  XCTAssertEqualObjects(photo[@"inputs"][@"Image"][@"name"], @"Avatar.png", @"%@", photo);

  NSDictionary<NSString *, id> *const wrongKind = [self _edit:@[
    @{@"op" : @"addResource", @"path" : [self _imagePath], @"as" : @"avatar"},
    @{@"op" : @"set", @"id" : [self _idOf:4100], @"inputs" : @ {@"Color" : @ {@"resource" : @"$avatar"}}},
  ]];
  XCTAssertNotNil(wrongKind[@"error"], @"%@", wrongKind);
}

- (void)test_mistakes_failBeforeAnythingChanges
{
  NSDictionary<NSString *, id> *const unused =
    [self _edit:@[ @{@"op" : @"addResource", @"path" : [self _imagePath], @"as" : @"avatar"} ]];
  XCTAssertTrue([DESafeString(unused[@"error"]) containsString:@"nothing uses the resource $avatar"], @"%@", unused);
  NSDictionary<NSString *, id> *const missing =
    [self _edit:@[ @{@"op" : @"addResource", @"path" : @"/nope/missing.png", @"as" : @"x"} ]];
  XCTAssertTrue([DESafeString(missing[@"error"]) containsString:@"no file at /nope/missing.png"], @"%@", missing);
  NSString *const unknown = [_files URLByAppendingPathComponent:@"notes.xyz"].path;
  [@"hello" writeToFile:unknown atomically:YES encoding:NSUTF8StringEncoding error:nil];
  NSDictionary<NSString *, id> *const unknownKind =
    [self _edit:@[ @{@"op" : @"addResource", @"path" : unknown, @"as" : @"x"} ]];
  XCTAssertTrue(
    [DESafeString(unknownKind[@"error"]) containsString:@"does not know this kind of file"], @"%@", unknownKind);
  XCTAssertEqual([self _readLayers].count, 1u);
}

- (void)test_add_aShaderLayer_withItsSource
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"red",
      @"prototype" : DEPatchPrototypeShaderLayer,
      @"parent" : [NSNull null],
      @"index" : @0,
      @"source" : kShaderSource
    },
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertNotNil([self _readLayers][DESafeString(result[@"created"][@"red"]) ?: @""]);
  NSDictionary<NSString *, id> *const broken = [self _edit:@[
    @{
      @"op" : @"add",
      @"prototype" : DEPatchPrototypeShaderLayer,
      @"parent" : [NSNull null],
      @"index" : @0,
      @"source" : @"half4 main(float2 p) { return nope; }"
    },
  ]];
  XCTAssertTrue([DESafeString(broken[@"error"]) containsString:@"does not compile"], @"%@", broken);
  XCTAssertEqual([self _readLayers].count, 2u, @"the broken one was rolled back");
}

@end

NS_ASSUME_NONNULL_END
