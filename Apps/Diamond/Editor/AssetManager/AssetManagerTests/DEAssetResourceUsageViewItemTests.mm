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

#import <AssetManager/DEAssetResourceUsageViewItem.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYContainer.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#pragma mark - Private Method Exposure

@interface DEAssetResourceUsageViewItem (Testing)
- (void)createSubpatchDetailWithName:(NSString *)name icon:(NSImage *)icon;
@end

#pragma mark - Tests

@interface DEAssetResourceUsageViewItemTests : XCTestCase
@end

@implementation DEAssetResourceUsageViewItemTests {
  DEAssetResourceUsageViewItem *_viewItem;
}

- (void)setUp
{
  [super setUp];
  _viewItem = [[DEAssetResourceUsageViewItem alloc] init];
}

- (void)tearDown
{
  _viewItem = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (DEComponent *)_componentWithName:(NSString *)name
                          prototype:(NSString *)prototype
                         patchGraph:(DEPatchGraph *)patchGraph
{
  return [DEComponent modelWithIdentifier:DEIdentifierCreate()
                                  builtin:0
                                prototype:prototype
                       componentReference:[DComponentReference emptyButNotSureWhatThisShouldBe]
                                     type:DEPatchTypeNormal
                                     name:name
                                   inputs:@[]
                                  outputs:@[]
                               patchGraph:patchGraph
                           layerHierarchy:nil
                               editorData:nil
                      replaceableBuiltins:nil
                         isPatchEphemeral:NO];
}

- (DERoot *)_rootWithPatchGraph:(DEPatchGraph *)patchGraph
{
  return [DERoot rootWithIdentifier:DEIdentifierCreate() patchGraph:patchGraph layerHierarchy:nil];
}

- (DEBuiltinInstance *)_createPatchWithIdentifier:(DEIdentifier)identifier
{
  return [DEBuiltinInstance modelWithIdentifier:identifier
                                        builtin:0
                                      prototype:@""
                             componentReference:[DComponentReference emptyButNotSureWhatThisShouldBe]
                                           type:DEPatchTypeNormal
                                           name:@""
                                         inputs:@[]
                                        outputs:@[]
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:nil
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

#pragma mark - setResourceUsageContainer: — Title Configuration

- (void)testSetResourceUsageContainer_SetsComponentTitleToContainerName
{
  DEComponent *container = [self _componentWithName:@"MyComponent"
                                          prototype:@"test.component"
                                         patchGraph:[DEPatchGraph empty]];

  [_viewItem setResourceUsageContainer:container];

  NSString *titleText = _viewItem.componentTitleField.attributedString.string;
  XCTAssertEqualObjects(titleText, @"MyComponent", @"Component title should display the container's name");
}

- (void)testSetResourceUsageContainer_TitleUsesDeTextSecondaryColor
{
  // The title must use deTextSecondary to maintain visual hierarchy in the
  // asset manager list. Using the wrong color breaks the design system.
  DEComponent *container = [self _componentWithName:@"StyledTitle"
                                          prototype:@"test.component"
                                         patchGraph:[DEPatchGraph empty]];

  [_viewItem setResourceUsageContainer:container];

  NSDictionary *attrs = [_viewItem.componentTitleField.attributedString attributesAtIndex:0 effectiveRange:nil];
  NSColor *actualColor = attrs[NSForegroundColorAttributeName];
  NSColor *expectedColor = [NSColor deTextSecondary];
  XCTAssertEqualObjects(actualColor, expectedColor, @"Title foreground color should be deTextSecondary");
}

#pragma mark - setResourceUsageContainer: — Container Type Branches

- (void)testSetResourceUsageContainer_WithRootContainer_AddsSubpatchChildren
{
  // Exercise the isRoot branch by verifying subpatch children are added.
  // This proves the method ran through the isRoot icon branch AND the subpatch loop.
  DEBuiltinInstance *patch = [self _createPatchWithIdentifier:100];
  DEPatchGraph *graph = [DEPatchGraph patchGraphWithPatches:@[ patch ] connections:@[]];
  DERoot *root = [self _rootWithPatchGraph:graph];

  [_viewItem setResourceUsageContainer:root];

  // Verify the subpatch was processed (proves the method ran to completion
  // through the isRoot icon branch AND the subpatch loop).
  XCTAssertEqual(_viewItem.root.children.count,
                 static_cast<NSUInteger>(2),
                 @"Root container with one patch should add one subpatch detail");
}

#pragma mark - setResourceUsageContainer: — Subpatch Details

- (void)testSetResourceUsageContainer_WithTwoPatches_AddsTwoSubpatchChildren
{
  // Each patch in the container's graph should produce one subpatch detail
  // child in the root container, in addition to the componentNameContainer.
  DEBuiltinInstance *patch1 = [self _createPatchWithIdentifier:100];
  DEBuiltinInstance *patch2 = [self _createPatchWithIdentifier:200];
  DEPatchGraph *graph = [DEPatchGraph patchGraphWithPatches:@[ patch1, patch2 ] connections:@[]];
  DEComponent *container = [self _componentWithName:@"WithPatches" prototype:@"test.component" patchGraph:graph];

  [_viewItem setResourceUsageContainer:container];

  XCTAssertEqual(_viewItem.root.children.count,
                 static_cast<NSUInteger>(3),
                 @"Root should have 3 children: componentNameContainer + 2 subpatch details");
}

- (void)testSetResourceUsageContainer_WithEmptyPatchGraph_OnlyHasNameContainer
{
  // When the container has no patches, only the componentNameContainer
  // should be present as a child of root.
  DEComponent *container = [self _componentWithName:@"Empty"
                                          prototype:@"test.component"
                                         patchGraph:[DEPatchGraph empty]];

  [_viewItem setResourceUsageContainer:container];

  XCTAssertEqual(_viewItem.root.children.count,
                 static_cast<NSUInteger>(1),
                 @"Root should have only the componentNameContainer when patch graph is empty");
}

#pragma mark - createSubpatchDetailWithName:icon:

- (void)testCreateSubpatchDetail_AddsOneChildToRoot
{
  // Each call should add exactly one child container to root for the subpatch row.
  NSUInteger childrenBefore = _viewItem.root.children.count;
  NSImage *icon = [[NSImage alloc] initWithSize:NSMakeSize(16, 16)];

  [_viewItem createSubpatchDetailWithName:@"TestSubpatch" icon:icon];

  XCTAssertEqual(_viewItem.root.children.count,
                 childrenBefore + 1,
                 @"createSubpatchDetailWithName:icon: should add exactly one child to root");
}

- (void)testCreateSubpatchDetail_WithNilIcon_StillAddsChild
{
  // The icon can be nil when image lookup fails (e.g., unknown prototype).
  // The method must still create the subpatch row to show the name.
  NSUInteger childrenBefore = _viewItem.root.children.count;

  [_viewItem createSubpatchDetailWithName:@"NoIcon" icon:nil];

  XCTAssertEqual(
    _viewItem.root.children.count, childrenBefore + 1, @"Subpatch detail should be added even when icon is nil");
}

@end
