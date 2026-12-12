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

#import <Model/DECanvasEditorData.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataBuilder.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEPatchEditorDataModelContractTests : XCTestCase
@end

@implementation DEPatchEditorDataModelContractTests

- (DEPatchEditorDataLibraryInfoExample *)example
{
  return [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:1
                                                                    name:@"example"
                                                                 heading:@"heading"
                                                                   image:@"image"
                                                                    file:@"file"
                                                                   video:@"video"
                                                                  poster:@"poster"
                                                                cssCover:YES];
}

- (DEPatchEditorDataLibraryInfo *)libraryInfo
{
  DEPatchEditorDataLibraryInfoBuilder *builder = [DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo];
  [builder withAbout:@"about"];
  [builder withDetails:@"details"];
  [builder withExampleImagesSemaphore:@"semaphore"];
  [builder withPlatform:@"macOS"];
  [builder withDeviceType:@"desktop"];
  [builder withSystem:@"system"];
  [builder withCategory:@"category"];
  [builder withAliases:@[ @"alias" ]];
  [builder withHotkeys:@[ @"hotkey" ]];
  [builder withTags:@[ @"tag" ]];
  [builder withRelatedPatches:@[ @"patch" ]];
  [builder withRelatedLayers:@[ @"layer" ]];
  [builder withUseNewDocumentation:YES];
  [builder withDisableGeneratedPreviewImages:YES];
  [builder withPreviewImagesDarkWash:YES];
  [builder withExampleImages:@{@"default" : @[ @1 ]}];
  [builder withDisableStylingPreviewImages:YES];
  [builder withEmbeddedExamples:@[ [self example] ]];
  [builder withAvailableInComponentsOnly:YES];
  [builder withIsDefaultVariant:YES];
  return [builder build];
}

- (DEPatchEditorDataJavascriptPrompt *)javascriptPrompt
{
  return [[DEPatchEditorDataJavascriptPrompt alloc] initWithUnsubmittedPrompt:@"javascript draft"
                                                               originalPrompt:@"javascript original"
                                                              additionalEdits:@[ @"javascript edit" ]
                                                                   lastRating:1
                                                           codeEditorExpanded:YES];
}

- (DEPatchEditorDataShaderPrompt *)shaderPrompt
{
  return [[DEPatchEditorDataShaderPrompt alloc] initWithUnsubmittedPrompt:@"shader draft"
                                                           originalPrompt:@"shader original"
                                                          additionalEdits:@[ @"shader edit" ]
                                                               lastRating:2
                                                       codeEditorExpanded:YES];
}

- (DERasterizedInfo *)rasterizedInfo
{
  const uint8_t bytes[] = {1};
  return [[DERasterizedInfo alloc] initWithData:[NSData dataWithBytes:bytes length:sizeof(bytes)]
                           resourcesIdentifiers:[NSSet setWithObject:@1]
                                        version:1];
}

- (DESelectedDevice *)selectedDevice
{
  return [[DESelectedDevice alloc] initWithKey:@"device"
                                    screenSize:CGSizeMake(11, 12)
                                   screenScale:2
                                      platform:@"iOS"
                                    deviceType:@"phone"
                              deviceIdentifier:@"device-id"];
}

- (DECanvasEditorData *)canvasEditorData
{
  return [[DECanvasEditorData alloc] initWithIdentifier:14
                                               position:CGPointMake(15, 16)
                                          resizableSize:CGSizeMake(17, 18)];
}

- (DEPatchEditorData *)editorData
{
  DEPatchEditorDataBuilder *builder = [DEPatchEditorDataBuilder patchEditorData];
  [builder withPosition:CGPointMake(1, 2)];
  [builder withHidden:YES];
  [builder withDeleteWith:[NSSet setWithObject:@3]];
  [builder withLayerId:4];
  [builder withInputCountMin:5];
  [builder withInputCountMax:6];
  [builder withOutputCountMin:7];
  [builder withOutputCountMax:8];
  [builder withUnlinkedPrototype:@"prototype"];
  [builder withUnlinkedComponentReferences:@[]];
  [builder withLibraryInfo:[self libraryInfo]];
  [builder withExpandedLayerGroups:[NSSet setWithObject:@9]];
  [builder withExpandedDataSections:[NSSet setWithObject:@"section"]];
  [builder withLockedLayers:[NSSet setWithObject:@10]];
  [builder withDocumentComponentOrdering:[NSOrderedSet orderedSetWithObject:@"component"]];
  [builder withSelectedDevice:[self selectedDevice]];
  [builder withSelectedDeviceColor:@"black"];
  [builder withJavascriptAPIVersion:13];
  [builder withJavascriptExpression:@"expression"];
  [builder withJavascriptPrompt:[self javascriptPrompt]];
  [builder withShaderPrompt:[self shaderPrompt]];
  [builder withComponentId:@"component-id"];
  [builder withVariableScope:static_cast<DEPatchEditorDataVariableScope>(1)];
  [builder withCanvasEditorData:[self canvasEditorData]];
  [builder withRasterizedHierarchy:[self rasterizedInfo]];
  [builder withNeedsAutoLayout:YES];
  [builder withScriptingMetadata:@{@"key" : @"value"}];
  [builder withIsGenerated:YES];
  [builder withGenerationSource:@"source"];
  [builder withGenerationIdentifier:@"generation-id"];
  [builder withFixedInputCount:19];
  return [builder build];
}

- (void)assertObject:(NSObject *)object matchesValues:(NSDictionary<NSString *, id> *)values
{
  [values enumerateKeysAndObjectsUsingBlock:^(NSString *key, id expectedValue, BOOL *stop) {
    id value = [object valueForKey:key];
    XCTAssertEqualObjects(value ?: NSNull.null, expectedValue, @"Unexpected builder value for %@", key);
  }];
}

- (void)testPatchEditorDataContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self editorData];
  };
  CGPoint alternatePosition = CGPointMake(20, 21);
  NSDictionary<NSString *, id> *alternates = @{
    @"position" : [NSValue valueWithBytes:&alternatePosition objCType:@encode(CGPoint)],
    @"hidden" : @NO,
    @"deleteWith" : [NSSet setWithObjects:@22, @23, nil],
    @"layerId" : @24,
    @"inputCountMin" : @25,
    @"inputCountMax" : @26,
    @"outputCountMin" : @27,
    @"outputCountMax" : @28,
    @"unlinkedPrototype" : NSNull.null,
    @"unlinkedComponentReferences" : @[ @"reference" ],
    @"libraryInfo" : [DEPatchEditorDataLibraryInfoBuilder.patchEditorDataLibraryInfo build],
    @"expandedLayerGroups" : [NSSet setWithObjects:@29, @30, nil],
    @"expandedDataSections" : [NSSet setWithObjects:@"other", @"section", nil],
    @"lockedLayers" : [NSSet setWithObjects:@31, @32, nil],
    @"documentComponentOrdering" : [NSOrderedSet orderedSetWithObjects:@"other", @"component", nil],
    @"selectedDevice" : [[DESelectedDevice alloc] initWithKey:@"other-device"
                                                   screenSize:CGSizeMake(33, 34)
                                                  screenScale:3
                                                     platform:nil
                                                   deviceType:nil
                                             deviceIdentifier:nil],
    @"selectedDeviceColor" : NSNull.null,
    @"javascriptAPIVersion" : @35,
    @"javascriptExpression" : NSNull.null,
    @"javascriptPrompt" : NSNull.null,
    @"shaderPrompt" : NSNull.null,
    @"componentId" : NSNull.null,
    @"variableScope" : @2,
    @"canvasEditorData" : NSNull.null,
    @"rasterizedHierarchy" : NSNull.null,
    @"needsAutoLayout" : @NO,
    @"scriptingMetadata" : @ {@"other" : @"value", @"second" : @"value"},
    @"isGenerated" : @NO,
    @"generationSource" : NSNull.null,
    @"generationIdentifier" : NSNull.null,
    @"fixedInputCount" : @36,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchEditorData.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchEditorDataBuilderPreservesEveryProperty
{
  DEPatchEditorData *model = [self editorData];
  DEPatchPosition position = model.position;
  NSDictionary<NSString *, id> *values = @{
    @"position" : [NSValue valueWithBytes:&position objCType:@encode(DEPatchPosition)],
    @"hidden" : @YES,
    @"deleteWith" : [NSSet setWithObject:@3],
    @"layerId" : @4,
    @"inputCountMin" : @5,
    @"inputCountMax" : @6,
    @"outputCountMin" : @7,
    @"outputCountMax" : @8,
    @"unlinkedPrototype" : @"prototype",
    @"unlinkedComponentReferences" : @[],
    @"libraryInfo" : [self libraryInfo],
    @"expandedLayerGroups" : [NSSet setWithObject:@9],
    @"expandedDataSections" : [NSSet setWithObject:@"section"],
    @"lockedLayers" : [NSSet setWithObject:@10],
    @"documentComponentOrdering" : [NSOrderedSet orderedSetWithObject:@"component"],
    @"selectedDevice" : [self selectedDevice],
    @"selectedDeviceColor" : @"black",
    @"javascriptAPIVersion" : @13,
    @"javascriptExpression" : @"expression",
    @"javascriptPrompt" : [self javascriptPrompt],
    @"shaderPrompt" : [self shaderPrompt],
    @"componentId" : @"component-id",
    @"variableScope" : @1,
    @"canvasEditorData" : [self canvasEditorData],
    @"rasterizedHierarchy" : [self rasterizedInfo],
    @"needsAutoLayout" : @YES,
    @"scriptingMetadata" : @ {@"key" : @"value"},
    @"isGenerated" : @YES,
    @"generationSource" : @"source",
    @"generationIdentifier" : @"generation-id",
    @"fixedInputCount" : @19,
  };

  [self assertObject:model matchesValues:values];
  DEPatchEditorData *rebuilt = [[DEPatchEditorDataBuilder patchEditorDataFromExistingPatchEditorData:model] build];
  XCTAssertEqualObjects(rebuilt, model);
}

- (void)testPatchEditorDataBuilderPreservesGeneratedDefaults
{
  DEPatchEditorData *model = [[DEPatchEditorDataBuilder new] build];
  DEPatchPosition position = CGPointZero;
  NSDictionary<NSString *, id> *values = @{
    @"position" : [NSValue valueWithBytes:&position objCType:@encode(DEPatchPosition)],
    @"hidden" : @NO,
    @"deleteWith" : NSNull.null,
    @"layerId" : @0,
    @"inputCountMin" : @0,
    @"inputCountMax" : @0,
    @"outputCountMin" : @0,
    @"outputCountMax" : @0,
    @"unlinkedPrototype" : NSNull.null,
    @"unlinkedComponentReferences" : NSNull.null,
    @"libraryInfo" : NSNull.null,
    @"expandedLayerGroups" : NSNull.null,
    @"expandedDataSections" : NSNull.null,
    @"lockedLayers" : NSNull.null,
    @"documentComponentOrdering" : NSNull.null,
    @"selectedDevice" : NSNull.null,
    @"selectedDeviceColor" : NSNull.null,
    @"javascriptAPIVersion" : @0,
    @"javascriptExpression" : NSNull.null,
    @"javascriptPrompt" : NSNull.null,
    @"shaderPrompt" : NSNull.null,
    @"componentId" : NSNull.null,
    @"variableScope" : @0,
    @"canvasEditorData" : NSNull.null,
    @"rasterizedHierarchy" : NSNull.null,
    @"needsAutoLayout" : @NO,
    @"scriptingMetadata" : NSNull.null,
    @"isGenerated" : @NO,
    @"generationSource" : NSNull.null,
    @"generationIdentifier" : NSNull.null,
    @"fixedInputCount" : @0,
  };

  [self assertObject:model matchesValues:values];
}

- (void)testPatchEditorDataLibraryInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self libraryInfo];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"about" : NSNull.null,
    @"details" : @"other-details",
    @"exampleImagesSemaphore" : @"other-semaphore",
    @"platform" : @"iOS",
    @"deviceType" : @"phone",
    @"system" : @"other-system",
    @"category" : @"other-category",
    @"aliases" : @[ @"alias", @"other-alias" ],
    @"hotkeys" : @[ @"hotkey", @"other-hotkey" ],
    @"tags" : @[ @"tag", @"other-tag" ],
    @"relatedPatches" : @[ @"patch", @"other-patch" ],
    @"relatedLayers" : @[ @"layer", @"other-layer" ],
    @"useNewDocumentation" : @NO,
    @"disableGeneratedPreviewImages" : @NO,
    @"previewImagesDarkWash" : @NO,
    @"exampleImages" : @ {@"default" : @[ @1, @2 ], @"other" : @[ @3 ]},
    @"disableStylingPreviewImages" : @NO,
    @"embeddedExamples" : @[],
    @"availableInComponentsOnly" : @NO,
    @"isDefaultVariant" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchEditorDataLibraryInfo.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchEditorDataLibraryInfoBuilderPreservesEveryProperty
{
  DEPatchEditorDataLibraryInfo *model = [self libraryInfo];
  NSDictionary<NSString *, id> *values = @{
    @"about" : @"about",
    @"details" : @"details",
    @"exampleImagesSemaphore" : @"semaphore",
    @"platform" : @"macOS",
    @"deviceType" : @"desktop",
    @"system" : @"system",
    @"category" : @"category",
    @"aliases" : @[ @"alias" ],
    @"hotkeys" : @[ @"hotkey" ],
    @"tags" : @[ @"tag" ],
    @"relatedPatches" : @[ @"patch" ],
    @"relatedLayers" : @[ @"layer" ],
    @"useNewDocumentation" : @YES,
    @"disableGeneratedPreviewImages" : @YES,
    @"previewImagesDarkWash" : @YES,
    @"exampleImages" : @ {@"default" : @[ @1 ]},
    @"disableStylingPreviewImages" : @YES,
    @"embeddedExamples" : @[ [self example] ],
    @"availableInComponentsOnly" : @YES,
    @"isDefaultVariant" : @YES,
  };

  [self assertObject:model matchesValues:values];
  DEPatchEditorDataLibraryInfo *rebuilt = [[DEPatchEditorDataLibraryInfoBuilder
    patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:model] build];
  XCTAssertEqualObjects(rebuilt, model);
}

- (void)testPatchEditorDataLibraryInfoBuilderPreservesGeneratedDefaults
{
  DEPatchEditorDataLibraryInfo *model = [[DEPatchEditorDataLibraryInfoBuilder new] build];
  NSDictionary<NSString *, id> *values = @{
    @"about" : NSNull.null,
    @"details" : NSNull.null,
    @"exampleImagesSemaphore" : NSNull.null,
    @"platform" : NSNull.null,
    @"deviceType" : NSNull.null,
    @"system" : NSNull.null,
    @"category" : NSNull.null,
    @"aliases" : NSNull.null,
    @"hotkeys" : NSNull.null,
    @"tags" : NSNull.null,
    @"relatedPatches" : NSNull.null,
    @"relatedLayers" : NSNull.null,
    @"useNewDocumentation" : @NO,
    @"disableGeneratedPreviewImages" : @NO,
    @"previewImagesDarkWash" : @NO,
    @"exampleImages" : NSNull.null,
    @"disableStylingPreviewImages" : @NO,
    @"embeddedExamples" : NSNull.null,
    @"availableInComponentsOnly" : @NO,
    @"isDefaultVariant" : @NO,
  };

  [self assertObject:model matchesValues:values];
}

- (void)testPatchEditorDataLibraryInfoExampleContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self example];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @2,
    @"name" : @"other-name",
    @"heading" : @"other-heading",
    @"image" : NSNull.null,
    @"file" : @"other-file",
    @"video" : NSNull.null,
    @"poster" : NSNull.null,
    @"cssCover" : @NO,
  };

  NSArray<NSString *> *failures =
    DEModelContractFailures(DEPatchEditorDataLibraryInfoExample.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
