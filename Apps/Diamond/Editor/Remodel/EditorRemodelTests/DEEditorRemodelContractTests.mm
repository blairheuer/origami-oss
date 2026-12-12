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

#import <EditorRemodel/DEEditorFocus.h>
#import <EditorRemodel/DESemaphoreWriterPatchSelection.h>
#import <EditorRemodel/DEWelcomeWindowComponentModel.h>
#import <EditorRemodel/DEWelcomeWindowItem.h>
#import <EditorRemodel/DEWelcomeWindowTemplateModel.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEEditorRemodelContractTests : XCTestCase
@end

@implementation DEEditorRemodelContractTests

- (DEWelcomeWindowComponentModel *)componentModel
{
  return [[DEWelcomeWindowComponentModel alloc] initWithTitle:@"title"
                                                    libraryID:@"library-id"
                                                      tagline:@"tagline"
                                                     imageURL:nil
                                                         tags:nil
                                                      npmName:@"npm-name"
                                                       author:@"author"
                                                      canEdit:YES
                                                     versions:@[]
                                                  lastUpdated:@"today"
                                                     markdown:nil
                                                    bannerURL:nil
                                                  isInstalled:YES];
}

- (DEWelcomeWindowTemplateModel *)templateModel
{
  return [[DEWelcomeWindowTemplateModel alloc] initWithTitle:@"title"
                                                     details:@"details"
                                                       image:nil
                                                        tags:nil
                                                       video:nil
                                                     content:@"content"
                                                      subdir:nil];
}

- (void)testEditorFocusContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                             target:DEEditorFocusTargetPatch
                                    selectedPatches:@[ @1 ]
                                       selectedPort:2
                              selectedPortComponent:3
                                selectedCanvasState:4
                                  selectedTextRange:NSMakeRange(5, 6)
                                            context:nil];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEEditorFocus.class, factory, @{
    @"responder" : @(DEEditorResponderLayers),
    @"target" : @(DEEditorFocusTargetPatchTitle),
    @"selectedPatches" : @[ @7, @8 ],
    @"selectedPort" : @8,
    @"selectedPortComponent" : @9,
    @"selectedCanvasState" : @10,
    @"selectedTextRange" : [NSValue valueWithRange:NSMakeRange(11, 12)],
    @"context" : @"context",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testWelcomeWindowComponentModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self componentModel];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEWelcomeWindowComponentModel.class, factory, @{
    @"title" : @"other-title",
    @"libraryID" : @"other-library-id",
    @"tagline" : @"other-tagline",
    @"imageURL" : [NSURL fileURLWithPath:@"/image"],
    @"tags" : [NSOrderedSet orderedSetWithObject:@"tag"],
    @"npmName" : @"other-npm-name",
    @"author" : @"other-author",
    @"canEdit" : @NO,
    @"versions" : @[ @"version" ],
    @"lastUpdated" : @"tomorrow",
    @"markdown" : @"markdown",
    @"bannerURL" : [NSURL fileURLWithPath:@"/banner"],
    @"isInstalled" : @NO,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testWelcomeWindowTemplateModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self templateModel];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEWelcomeWindowTemplateModel.class, factory, @{
    @"title" : @"other-title",
    @"details" : @"other-details",
    @"image" : [[NSImage alloc] initWithSize:NSMakeSize(1, 1)],
    @"tags" : [NSOrderedSet orderedSetWithObject:@"tag"],
    @"video" : [AVMutableComposition composition],
    @"content" : @"other-content",
    @"subdir" : @"subdir",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testSemaphoreWriterPatchSelectionFactoriesAndMatchers
{
  id patchInstance = [NSObject new];
  id patchContainer = [NSObject new];
  DESemaphoreWriterPatchSelection *instanceSelection =
    [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:patchInstance];
  DESemaphoreWriterPatchSelection *containerSelection =
    [DESemaphoreWriterPatchSelection patchContainerWithPatchContainer:patchContainer];

  __block NSUInteger matchedCases = 0;
  [instanceSelection
    matchPatchInstance:^(id matchedPatchInstance) {
      XCTAssertEqual(matchedPatchInstance, patchInstance);
      matchedCases |= 1;
    }
        patchContainer:nil];
  [containerSelection matchPatchInstance:nil
                          patchContainer:^(id matchedPatchContainer) {
                            XCTAssertEqual(matchedPatchContainer, patchContainer);
                            matchedCases |= 2;
                          }];

  XCTAssertEqual(matchedCases, 3u);
  XCTAssertEqual([instanceSelection copy], instanceSelection);
  XCTAssertEqualObjects(instanceSelection,
                        [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:patchInstance]);
  XCTAssertEqual(instanceSelection.hash,
                 [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:patchInstance].hash);
  XCTAssertNotEqualObjects(instanceSelection, containerSelection);
  XCTAssertTrue([instanceSelection.description containsString:@"patchInstance"]);
  XCTAssertTrue([containerSelection.description containsString:@"patchContainer"]);
}

- (void)testWelcomeWindowItemFactoriesAndMatchers
{
  DEWelcomeWindowTemplateModel *templateModel = [self templateModel];
  DEWelcomeWindowComponentModel *componentModel = [self componentModel];
  DEWelcomeWindowItem *templateItem = [DEWelcomeWindowItem templateWithModel:templateModel];
  DEWelcomeWindowItem *componentItem = [DEWelcomeWindowItem componentWithModel:componentModel];

  __block NSUInteger matchedCases = 0;
  [templateItem
    matchTemplate:^(DEWelcomeWindowTemplateModel *model) {
      XCTAssertEqual(model, templateModel);
      matchedCases |= 1;
    }
        component:nil];
  [componentItem matchTemplate:nil
                     component:^(DEWelcomeWindowComponentModel *model) {
                       XCTAssertEqual(model, componentModel);
                       matchedCases |= 2;
                     }];

  XCTAssertEqual(matchedCases, 3u);
  XCTAssertEqual([templateItem copy], templateItem);
  XCTAssertEqualObjects(templateItem, [DEWelcomeWindowItem templateWithModel:templateModel]);
  XCTAssertEqual(templateItem.hash, [DEWelcomeWindowItem templateWithModel:templateModel].hash);
  XCTAssertNotEqualObjects(templateItem, componentItem);
  XCTAssertTrue([templateItem.description containsString:@"model"]);
  XCTAssertTrue([componentItem.description containsString:@"model"]);
}

@end
