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

#import <EditorLib/DEColorUsageStyleAndModel.h>
#import <EditorLib/DEEditorState.h>
#import <EditorLib/DEPatchLayoutInformation.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchPlatformModel.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorLib/DERendererInspector.h>
#import <EditorLib/DEShowDeleteComponentConfirmationComponent.h>
#import <EditorLib/DESystemMakerCompositionBundle.h>
#import <EditorLib/DESystemMakerModel.h>
#import <EditorLib/DEWelcomeWindowSidebarSectionItem.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEEditorLibRemainingModelContractTests : XCTestCase
@end

@implementation DEEditorLibRemainingModelContractTests

- (void)testSystemMakerCompositionBundleContractCoversEveryStoredProperty
{
  id composition = @"composition";
  id rootValues = @"root-values";
  id rootResources = @"root-resources";
  id components = @{@"prototype" : @"component"};
  DEModelFactory factory = ^{
    return [[DESystemMakerCompositionBundle alloc] initWithComposition:composition
                                                            rootValues:rootValues
                                                         rootResources:rootResources
                                                 allDocumentComponents:components];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemMakerCompositionBundle.class, factory, @{
    @"composition" : @"other-composition",
    @"rootValues" : @"other-root-values",
    @"rootResources" : @"other-root-resources",
    @"allDocumentComponentsOfTheComposition" : @ {
      @"other-prototype" : @"other-component",
      @"second-prototype" : @"second-component",
    },
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchLibraryMainContractCoversEveryStoredProperty
{
  id libraryInfo = @"library-info";
  DEModelFactory factory = ^{
    return [[DEPatchLibraryMain alloc] initWithMain:nil
                             instanceOverrideValues:[DIdentifierDictionary new]
                                        libraryInfo:libraryInfo];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchLibraryMain.class, factory, @{
    @"main" : @"main",
    @"instanceOverrideValues" : @"other-override-values",
    @"libraryInfo" : @"other-library-info",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testSystemMakerModelContractCoversEveryStoredProperty
{
  id info = @"info";
  id components = @[ @"component" ];
  DEModelFactory factory = ^{
    return [DESystemMakerModel newWithSystemInfo:info
                               makerDocumentURLs:@[ [NSURL fileURLWithPath:@"/document.origami"] ]
                                      components:components
                                 typeKitFilename:@"type.json"
                                         typeKit:@{@"type" : @1}
                                colorKitFilename:@"color.json"
                                        colorKit:@{@"color" : @1}];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemMakerModel.class, factory, @{
    @"info" : @"other-info",
    @"makerDocumentURLs" : @[ [NSURL fileURLWithPath:@"/other.origami"], [NSURL fileURLWithPath:@"/second.origami"] ],
    @"components" : @[ @"other-component", @"second-component" ],
    @"typeKit" : @ {@"other-type" : @2, @"second-type" : @3},
    @"colorKit" : @ {@"other-color" : @2, @"second-color" : @3},
    @"colorKitFilename" : @"other-color.json",
    @"typeKitFilename" : @"other-type.json",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testShowDeleteComponentConfirmationComponentContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEShowDeleteComponentConfirmationComponent alloc] initWithName:@"name" numberOfInstances:1];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEShowDeleteComponentConfirmationComponent.class, factory, @{
    @"name" : @"other-name",
    @"numberOfInstances" : @2,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testEditorStateContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id focus = @"focus";
    return [[DEEditorState alloc] initWithCurrentContainerID:1 focus:focus selectedRenderer:2];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEEditorState.class, factory, @{
    @"currentContainerID" : @3,
    @"focus" : @"other-focus",
    @"selectedRenderer" : @4,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testColorUsageStyleAndModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id usageStyle = @"usage-style";
    id styleModel = @"style-model";
    return [[DEColorUsageStyleAndModel alloc] initWithUsageStyle:usageStyle styleModel:styleModel];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEColorUsageStyleAndModel.class, factory, @{
    @"usageStyle" : @"other-usage-style",
    @"styleModel" : @"other-style-model",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPlatformModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchPlatformModel alloc] initWithPlatform:@"platform" displayName:@"display-name"];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPlatformModel.class, factory, @{
    @"platform" : @"other-platform",
    @"displayName" : @"other-display-name",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testRendererInspectorContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id inspector = @"inspector";
    return [[DERendererInspector alloc] initWithInspector:inspector
                                   rootRendererIdentifier:1
                                            resizableSize:CGSizeMake(2, 3)];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DERendererInspector.class, factory, @{
    @"inspector" : @"other-inspector",
    @"rootRendererIdentifier" : @4,
    @"resizableSize" : [NSValue valueWithSize:NSMakeSize(5, 6)],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchLayoutInformationContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id inputs = @[ @"input" ];
    id outputs = @[ @"output" ];
    return [[DEPatchLayoutInformation alloc] initWithPosition:CGPointMake(1, 2)
                                                         size:CGSizeMake(3, 4)
                                                       inputs:inputs
                                                      outputs:outputs];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchLayoutInformation.class, factory, @{
    @"position" : [NSValue valueWithPoint:NSMakePoint(5, 6)],
    @"size" : [NSValue valueWithSize:NSMakeSize(7, 8)],
    @"inputs" : @[ @"input", @"other-input" ],
    @"outputs" : @[ @"output", @"other-output" ],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchUpgradeResultContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id insertionModel = @"insertion-model";
    return [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                    currentContainerInsertionModelWithUpgrades:insertionModel];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchUpgradeResult.class, factory, @{
    @"upgradedPatch" : @"upgraded-patch",
    @"currentContainerInsertionModelWithUpgrades" : @"other-insertion-model",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testWelcomeWindowSidebarSectionItemContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id items = @[ @"item" ];
    return [[DEWelcomeWindowSidebarSectionItem alloc] initWithTitle:@"title"
                                                        buttonTitle:nil
                                                              items:items
                                                            section:DEWelcomeWindowSectionNewFile];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEWelcomeWindowSidebarSectionItem.class, factory, @{
    @"title" : @"other-title",
    @"buttonTitle" : @"button-title",
    @"items" : @[ @"item", @"other-item" ],
    @"section" : @2,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
