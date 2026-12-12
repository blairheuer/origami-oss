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

#import <Model/DComponentReference+Utils.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataLibraryInfo+Utils.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>
#import <DiamondPreferences/DEPreferences.h>

@interface DEPatchEditorDataTests : XCTestCase
@end

@implementation DEPatchEditorDataTests

// Use to "test" both go to and from dictionary representations.
static DEPatchEditorData *_toFromDict(DEPatchEditorData *const ped)
{
  return [DEPatchEditorData fromDictionaryRepresentation:ped.dictionaryRepresentation];
}

- (void)test_emptyRootEditorData
{
  auto *const e = [DEPatchEditorData emptyRootEditorData];
  XCTAssertTrue(CGPointEqualToPoint(e.position, CGPointZero));
  XCTAssertEqual(e.hidden, NO);
  XCTAssertEqualObjects(e.deleteWith, nil);
  XCTAssertEqual(e.layerId, DEIdentifierInvalid);
  XCTAssertEqual(e.inputCountMin, 0);
  XCTAssertEqual(e.inputCountMax, 0);
  XCTAssertEqual(e.outputCountMin, 0);
  XCTAssertEqual(e.outputCountMax, 0);
  XCTAssertEqualObjects(e.unlinkedPrototype, nil);
  XCTAssertEqualObjects(e.unlinkedComponentReferences, nil);
  XCTAssertEqualObjects(e.rasterizedHierarchy, nil);
  XCTAssertEqual(e.needsAutoLayout, NO);
  XCTAssertEqual(e.variableScope, DEPatchEditorDataVariableScope::Local);
  XCTAssertEqualObjects(e.libraryInfo, [DEPatchEditorDataLibraryInfo empty]);
  XCTAssertEqualObjects(e.expandedLayerGroups, nil);
  XCTAssertEqualObjects(e.expandedDataSections, nil);
  XCTAssertEqualObjects(e.documentComponentOrdering, nil);
  XCTAssertEqual(e.javascriptAPIVersion, 0);
  XCTAssertEqualObjects(e.javascriptPrompt, nil);
  XCTAssertEqualObjects(e.javascriptExpression, nil);
  XCTAssertEqualObjects(e.lockedLayers, nil);
  XCTAssertEqualObjects(e.componentId, nil);
  XCTAssertEqualObjects(e.canvasEditorData, nil);
  XCTAssertEqualObjects(e.scriptingMetadata, nil);
}

+ (void)test_editorDataWithPosition
{
  const auto originalValue = CGPointMake(10, 20);
  auto *const original = [DEPatchEditorData editorDataWithPosition:originalValue];
  XCTAssertTrue(CGPointEqualToPoint(original.position, originalValue));

  // To/from dictionary handled in test_withPosition below.
}

- (void)test_withPosition
{
  const auto originalValue = CGPointZero;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertTrue(CGPointEqualToPoint(original.position, originalValue));

  const auto updatedValue = CGPointMake(10, 20);
  auto *const updated = [original withPosition:updatedValue];
  XCTAssertTrue(CGPointEqualToPoint(updated.position, updatedValue));

  auto *const restored = [updated withPosition:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertTrue(CGPointEqualToPoint(originalToFromDict.position, originalValue));

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertTrue(CGPointEqualToPoint(updatedToFromDict.position, updatedValue));
}

- (void)test_withLayerId
{
  const auto originalValue = DEIdentifierInvalid;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.layerId, originalValue);

  const auto updatedValue = DEIdentifierCreate();
  auto *const updated = [original withLayerId:updatedValue];
  XCTAssertEqual(updated.layerId, updatedValue);

  auto *const restored = [updated withLayerId:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.layerId, originalValue);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.layerId, updatedValue);
}

- (void)test_withHidden
{
  const auto originalValue = NO;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.hidden, originalValue);

  const auto updatedValue = YES;
  auto *const updated = [original withHidden:updatedValue];
  XCTAssertEqual(updated.hidden, updatedValue);

  auto *const restored = [updated withHidden:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.hidden, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.hidden, originalValue);
}

- (void)test_byExpandingLayerPatch
{
  NSSet<NSNumber *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.expandedLayerGroups, originalValue);

  auto *const updatedValue = [NSSet setWithObject:@1];
  auto *const updated = [original byExpandingLayerPatch:1];
  XCTAssertEqualObjects(updated.expandedLayerGroups, updatedValue);

  const auto updatedValue2 = [NSSet setWithObjects:@1, @2, nil];
  auto *const updated2 = [updated byExpandingLayerPatch:2];
  XCTAssertEqualObjects(updated2.expandedLayerGroups, updatedValue2);

  // To/from dictionary handled in test_withExpandedLayerGroups below.
}

- (void)test_withExpandedLayerGroups
{
  NSSet<NSNumber *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.expandedLayerGroups, originalValue);

  auto *const updatedValue = [NSSet setWithObject:@1];
  auto *const updated = [original withExpandedLayerGroups:updatedValue];
  XCTAssertEqualObjects(updated.expandedLayerGroups, updatedValue);

  auto *const restored = [updated withExpandedLayerGroups:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.expandedLayerGroups, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.expandedLayerGroups, originalValue);
}

- (void)test_withLockedLayers
{
  NSSet<NSNumber *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.lockedLayers, originalValue);

  auto *const updatedValue = [NSSet setWithObject:@1];
  auto *const updated = [original withLockedLayers:updatedValue];
  XCTAssertEqualObjects(updated.lockedLayers, updatedValue);

  auto *const restored = [updated withLockedLayers:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.lockedLayers, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.lockedLayers, originalValue);
}

- (void)test_withDocumentComponentOrdering
{
  NSOrderedSet<NSString *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.documentComponentOrdering, originalValue);

  auto *const updatedValue = [[NSOrderedSet alloc] initWithObjects:@"com.facebook.one", @"com.facebook.two", nil];
  auto *const updated = [original withDocumentComponentOrdering:updatedValue];
  XCTAssertEqualObjects(updated.documentComponentOrdering, updatedValue);

  auto *const withVirtualSublayerValue = [[NSOrderedSet alloc]
    initWithObjects:@"com.facebook.one",
                    @"com.facebook.two",
                    [NSString stringWithFormat:@"%@.three", DEPatchPrototypeVirtualSublayerPrefix],
                    nil];
  auto *const withVirtualSublayer = [original withDocumentComponentOrdering:withVirtualSublayerValue];
  XCTAssertEqualObjects(
    withVirtualSublayer.documentComponentOrdering, updatedValue, @"Virtual sublayer should be filtered out.");

  auto *const restored = [updated withDocumentComponentOrdering:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.documentComponentOrdering, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.documentComponentOrdering, originalValue);
}

- (void)test_withSelectedDevice
{
  DESelectedDevice *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.selectedDevice, originalValue);

  auto *const updatedValue = [[DESelectedDevice alloc] initWithKey:@"key"
                                                        screenSize:CGSizeMake(10, 20)
                                                       screenScale:2.
                                                          platform:@"platform"
                                                        deviceType:@"deviceType"
                                                  deviceIdentifier:@"deviceIdentifier"];
  auto *const updated = [original withSelectedDevice:updatedValue];
  XCTAssertEqualObjects(updated.selectedDevice, updatedValue);

  auto *const restored = [updated withSelectedDevice:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.selectedDevice, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.selectedDevice, originalValue);
}

- (void)test_withCanvasEditorData
{
  DECanvasEditorData *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.canvasEditorData, originalValue);

  auto *const updatedValue = [[DECanvasEditorData alloc] initWithIdentifier:DEIdentifierCreate()
                                                                   position:CGPointMake(10, 20)
                                                              resizableSize:CGSizeMake(30, 40)];
  auto *const updated = [original withCanvasEditorData:updatedValue];
  XCTAssertEqualObjects(updated.canvasEditorData, updatedValue);

  auto *const restored = [updated withCanvasEditorData:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.canvasEditorData, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.canvasEditorData, originalValue);
}

- (void)test_withDeleteWith
{
  NSSet<NSNumber *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.deleteWith, originalValue);

  auto *const updatedValue = [NSSet setWithObject:@1];
  auto *const updated = [original withDeleteWith:updatedValue];
  XCTAssertEqualObjects(updated.deleteWith, updatedValue);

  auto *const restored = [updated withDeleteWith:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.deleteWith, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.deleteWith, originalValue);
}

- (void)test_modelWithLibraryInfo
{
  auto *const originalValue = [DEPatchEditorDataLibraryInfo empty];
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.libraryInfo, originalValue);

  auto *const updatedValue = [[DEPatchEditorDataLibraryInfo alloc]
                    initWithAbout:@"about"
                          details:@"details"
           exampleImagesSemaphore:@"example"
                         platform:@"platform"
                       deviceType:nil // This is actually not persisted, need to look at that separately.
                           system:@"system"
                         category:@"category"
                          aliases:@[ @"alias" ]
                          hotkeys:@[ @"h" ]
                             tags:@[ @"tag" ]
                   relatedPatches:@[ @"com.facebook.relatedPatch" ]
                    relatedLayers:@[ @"com.facebook.relatedLayer" ]
              useNewDocumentation:YES
    disableGeneratedPreviewImages:YES
            previewImagesDarkWash:YES
                    exampleImages:@{@"default" : @[ @1 ]}
      disableStylingPreviewImages:YES
                 embeddedExamples:@[ [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:100
                                                                                                name:@"name"
                                                                                             heading:@"heading"
                                                                                               image:@"image"
                                                                                                file:@"file"
                                                                                               video:@"video"
                                                                                              poster:@"poster"
                                                                                            cssCover:YES] ]
        availableInComponentsOnly:YES
                 isDefaultVariant:YES];
  auto *const updated = [original modelWithLibraryInfo:updatedValue];
  XCTAssertEqualObjects(updated.libraryInfo, updatedValue);

  auto *const restored = [updated modelWithLibraryInfo:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.libraryInfo, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.libraryInfo, originalValue);
}

- (void)test_withUnlinkedPrototype
{
  NSString *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.unlinkedPrototype, originalValue);

  auto *const updatedValue = @"com.facebook.unlinkedPrototype";
  auto *const updated = [original withUnlinkedPrototype:updatedValue];
  XCTAssertEqualObjects(updated.unlinkedPrototype, updatedValue);

  auto *const restored = [updated withUnlinkedCleared];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.unlinkedPrototype, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.unlinkedPrototype, originalValue);
}

- (void)test_withUnlinkedComponentReference
{
  NSString *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.unlinkedComponentReferences, originalValue);

  auto *const componentReference1 =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID generate]
                                      versionUUID:[DComponentReferenceVersionUUID generate]
                                  legacyPrototype:@"foo.bar"];
  auto *const updatedValue = @[ componentReference1 ];
  auto *const updated = [original withUnlinkedComponentReference:componentReference1];
  XCTAssertEqualObjects(updated.unlinkedComponentReferences, updatedValue);

  // Should keep pushing onto the array of unlinked component references.
  auto *const componentReference2 =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID generate]
                                      versionUUID:[DComponentReferenceVersionUUID generate]
                                  legacyPrototype:@"foo.baz"];
  auto *const updatedValue2 = @[ componentReference2, componentReference1 ];
  auto *const updated2 = [updated withUnlinkedComponentReference:componentReference2];
  XCTAssertEqualObjects(updated2.unlinkedComponentReferences, updatedValue2);

  auto *const restored = [updated withUnlinkedCleared];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.unlinkedComponentReferences, updatedValue);

  auto *const updated2ToFromDict = _toFromDict(updated2);
  XCTAssertEqualObjects(updated2ToFromDict.unlinkedComponentReferences, updatedValue2);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.unlinkedComponentReferences, originalValue);
}

- (void)test_modelWithJavascriptExpression
{
  NSString *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.javascriptExpression, originalValue);

  auto *const updatedValue = @"var x = 2;";
  auto *const updated = [original modelWithJavascriptExpression:updatedValue];
  XCTAssertEqualObjects(updated.javascriptExpression, updatedValue);

  auto *const restored = [updated modelWithJavascriptExpression:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.javascriptExpression, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.javascriptExpression, originalValue);
}

- (void)test_withComponentId
{
  NSString *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.componentId, originalValue);

  auto *const updatedValue = @"com.facebook.component";
  auto *const updated = [original withComponentId:updatedValue];
  XCTAssertEqualObjects(updated.componentId, updatedValue);

  auto *const restored = [updated withComponentId:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.componentId, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.componentId, originalValue);
}

- (void)test_modelWithVariableScope
{
  const auto originalValue = DEPatchEditorDataVariableScope::Local;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.variableScope, originalValue);

  const auto updatedValue = DEPatchEditorDataVariableScope::Global;
  auto *const updated = [original modelWithVariableScope:updatedValue];
  XCTAssertEqual(updated.variableScope, updatedValue);

  auto *const restored = [updated modelWithVariableScope:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.variableScope, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.variableScope, originalValue);
}

- (void)test_withExpandedDataSections
{
  NSSet<NSString *> *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.expandedDataSections, originalValue);

  auto *const updatedValue = [NSSet setWithObject:@"one"];
  auto *const updated = [original withExpandedDataSections:updatedValue];
  XCTAssertEqualObjects(updated.expandedDataSections, updatedValue);

  auto *const restored = [updated withExpandedDataSections:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.expandedDataSections, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.expandedDataSections, originalValue);
}

- (void)test_withRasterizedHierarchy
{
  DERasterizedInfo *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.rasterizedHierarchy, originalValue);

  auto *const updatedValue =
    [[DERasterizedInfo alloc] initWithData:static_cast<NSData *>([@"Hello" dataUsingEncoding:NSUTF8StringEncoding])
                      resourcesIdentifiers:[NSSet setWithObject:@1]
                                   version:1];
  auto *const updated = [original withRasterizedHierarchy:updatedValue];
  XCTAssertEqualObjects(updated.rasterizedHierarchy, updatedValue);

  auto *const restored = [updated withRasterizedHierarchy:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.rasterizedHierarchy, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.rasterizedHierarchy, originalValue);
}

- (void)test_withNeedsAutoLayout
{
  const auto originalValue = NO;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.needsAutoLayout, originalValue);

  const auto updatedValue = YES;
  auto *const updated = [original withNeedsAutoLayout:updatedValue];
  XCTAssertEqual(updated.needsAutoLayout, updatedValue);

  auto *const restored = [updated withNeedsAutoLayout:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.needsAutoLayout, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.needsAutoLayout, originalValue);
}

- (void)test_withInputCountMin
{
  const auto originalValue = 0;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.inputCountMin, originalValue);

  const auto updatedValue = defaultPortCountMin;
  auto *const updated = [original withInputCountMin:updatedValue];
  XCTAssertEqual(updated.inputCountMin, updatedValue);

  auto *const restored = [updated withInputCountMin:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.inputCountMin, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.inputCountMin, originalValue);
}

- (void)test_withInputCountMax
{
  const auto originalValue = 0;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.inputCountMax, originalValue);

  const auto updatedValue = defaultPortCountMax;
  auto *const updated = [original withInputCountMax:updatedValue];
  XCTAssertEqual(updated.inputCountMax, updatedValue);

  auto *const restored = [updated withInputCountMax:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.inputCountMax, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.inputCountMax, originalValue);
}

- (void)test_withOutputCountMin
{
  const auto originalValue = 0;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.outputCountMin, originalValue);

  const auto updatedValue = defaultPortCountMax;
  auto *const updated = [original withOutputCountMin:updatedValue];
  XCTAssertEqual(updated.outputCountMin, updatedValue);

  auto *const restored = [updated withOutputCountMin:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.outputCountMin, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.outputCountMin, originalValue);
}

- (void)test_withOutputCountMax
{
  const auto originalValue = 0;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqual(original.outputCountMax, originalValue);

  const auto updatedValue = defaultPortCountMax;
  auto *const updated = [original withOutputCountMax:updatedValue];
  XCTAssertEqual(updated.outputCountMax, updatedValue);

  auto *const restored = [updated withOutputCountMax:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqual(updatedToFromDict.outputCountMax, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqual(originalToFromDict.outputCountMax, originalValue);
}

- (void)test_withScriptingMetadata
{
  JSONObj *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.scriptingMetadata, originalValue);

  auto *const updatedValue = @{@"hello" : @"world"};
  auto *const updated = [original withScriptingMetadata:updatedValue];
  XCTAssertEqualObjects(updated.scriptingMetadata, updatedValue);

  auto *const restored = [updated withScriptingMetadata:originalValue];
  XCTAssertEqualObjects(restored, original);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.scriptingMetadata, updatedValue);

  auto *const originalToFromDict = _toFromDict(original);
  XCTAssertEqualObjects(originalToFromDict.scriptingMetadata, originalValue);
}

- (void)test_withJavascriptPrompt
{
  DEPatchEditorDataJavascriptPrompt *const originalValue = nil;
  auto *const original = [DEPatchEditorData emptyRootEditorData];
  XCTAssertEqualObjects(original.javascriptPrompt, originalValue);

  DEPatchEditorDataJavascriptPrompt *const updatedPrompt =
    [[DEPatchEditorDataJavascriptPrompt alloc] initWithUnsubmittedPrompt:@""
                                                          originalPrompt:@"Hello, world"
                                                         additionalEdits:@[]
                                                              lastRating:0
                                                      codeEditorExpanded:NO];
  auto *const updated = [original withJavascriptPrompt:updatedPrompt];
  XCTAssertEqualObjects(updated.javascriptPrompt, updatedPrompt);

  auto *const updatedToFromDict = _toFromDict(updated);
  XCTAssertEqualObjects(updatedToFromDict.javascriptPrompt, updatedPrompt);

  DEPatchEditorDataJavascriptPrompt *const withEdits =
    [[DEPatchEditorDataJavascriptPrompt alloc] initWithUnsubmittedPrompt:@""
                                                          originalPrompt:updatedPrompt.originalPrompt
                                                         additionalEdits:@[ @"edit" ]
                                                              lastRating:0
                                                      codeEditorExpanded:NO];

  auto *const updatedEdits = [updated withJavascriptPrompt:withEdits];
  XCTAssertEqual(updatedEdits.javascriptPrompt.additionalEdits.count, 1);
  XCTAssertEqualObjects(updatedEdits.javascriptPrompt.additionalEdits.firstObject, @"edit");

  auto *const updatedToFromDictEdits = _toFromDict(updatedEdits);
  XCTAssertEqualObjects(updatedToFromDictEdits.javascriptPrompt, withEdits);
  XCTAssertEqualObjects(updatedToFromDictEdits.javascriptPrompt.additionalEdits.firstObject, @"edit");
}

@end
