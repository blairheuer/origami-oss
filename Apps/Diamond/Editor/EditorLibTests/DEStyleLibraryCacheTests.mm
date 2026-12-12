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

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <EditorLib/DEColorKitModel+Mutation.h>
#import <EditorLib/DESharedStyledSystems.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorLib/DEStyledSystemInfo+Search.h>
#import <EditorLib/DETypeKitModel+Mutation.h>
#import <EditorUtils/DEUndoManager.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel.h>

#import "DEColorKitTestUtils.h"
#import "DETypeKitTestUtils.h"

static DESystemSemanticVersionModel *_cacheTestSemanticVersion(NSUInteger major)
{
  return [[DESystemSemanticVersionModel alloc] initWithMajor:major minor:0 revision:0];
}

@interface DEStyleLibraryCacheTests : XCTestCase
@end

@implementation DEStyleLibraryCacheTests {
  id _mockEngineBridge;
  id _mockUndoManager;
  DEStyleLibrary *_styleLibrary;
  DESharedStyledSystems *_sharedSystems;
}

- (void)setUp
{
  [super setUp];
  _mockEngineBridge = OCMClassMock([DEEngineBridge class]);
  _mockUndoManager = OCMClassMock([DEUndoManager class]);
  _styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:_mockEngineBridge undoManager:_mockUndoManager];
  _sharedSystems = [DESharedStyledSystems new];
}

- (void)tearDown
{
  [_mockEngineBridge stopMocking];
  [_mockUndoManager stopMocking];
  _styleLibrary = nil;
  _sharedSystems = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (void)_registerAlphaSystem
{
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:_cacheTestSemanticVersion(1)
                          systemID:@"com.alpha.fds"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];
  [_sharedSystems registerSystem:systemModel];
  [_styleLibrary setSharedStyleSystems:_sharedSystems];
}

- (DEStyledSystemInfo *)_alphaSystemInfo
{
  return [[DEStyledSystemInfo alloc]
    initWithIdentifier:@"com.alpha.fds"
                  name:@"Alpha"
         colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
          typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]];
}

- (DESystemInfoModel *)_alphaSystemModelWithTypeKitVersion:(NSUInteger)version
{
  DETypeKitModel *typeKit = [DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile];
  if (version > 0) {
    typeKit = [typeKit modelWithVersion:version];
  }
  return [DESystemInfoModel newWithName:@"Alpha"
                    detailedDescription:@"Alpha"
                                 author:nil
                        semanticVersion:_cacheTestSemanticVersion(1)
                               systemID:@"com.alpha.fds"
                         legacySystemID:nil
                            packageName:@""
                                 colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                             textStyles:typeKit
                      iconImagesByScale:nil
                 thumbnailImagesByScale:nil];
}

#pragma mark - systemWithIdentifier Tests

- (void)testSystemWithIdentifier_WhenEmptyString_ReturnsNil
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *result = [_styleLibrary systemWithIdentifier:@""];
  XCTAssertNil(result, @"Empty identifier should return nil");
}

- (void)testSystemWithIdentifier_WhenCached_ReturnsCachedVersion
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *cached = [self _alphaSystemInfo];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : cached}];
  DEStyledSystemInfo *result = [_styleLibrary systemWithIdentifier:@"com.alpha.fds"];
  XCTAssertEqualObjects(result, cached, @"Should return cached document version");
}

- (void)testSystemWithIdentifier_WhenNotCached_FallsBackToLibrary
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *result = [_styleLibrary systemWithIdentifier:@"com.alpha.fds"];
  XCTAssertNotNil(result, @"Should find system in shared library");
  XCTAssertEqualObjects(result.identifier, @"com.alpha.fds", @"Identifier should match");
}

- (void)testSystemWithIdentifier_WhenNotFound_ReturnsNil
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *result = [_styleLibrary systemWithIdentifier:@"com.nonexistent"];
  XCTAssertNil(result, @"Unknown identifier should return nil");
}

#pragma mark - stylesToUpgrade Tests

- (void)testStylesToUpgrade_WhenCachedMatchesShared_ReturnsEmpty
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *shared = [_sharedSystems styledSystemWithIdentifier:@"com.alpha.fds"];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : shared}];
  NSDictionary *upgrades = [_styleLibrary stylesToUpgrade];
  XCTAssertEqual(upgrades.count, 0u, @"No upgrades when cached matches shared");
}

- (void)testStylesToUpgrade_WhenCachedDiffers_ReturnsUpgrades
{
  [_sharedSystems registerSystem:[self _alphaSystemModelWithTypeKitVersion:0]];
  DEStyledSystemInfo *oldSys = [_sharedSystems styledSystemWithIdentifier:@"com.alpha.fds"];
  [_styleLibrary setSharedStyleSystems:_sharedSystems];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : oldSys}];

  [_sharedSystems registerSystem:[self _alphaSystemModelWithTypeKitVersion:2]];
  [_styleLibrary setSharedStyleSystems:_sharedSystems];

  NSDictionary *upgrades = [_styleLibrary stylesToUpgrade];
  XCTAssertEqual(upgrades.count, 1u, @"Should have one system to upgrade");
  XCTAssertNotNil(upgrades[@"com.alpha.fds"], @"Alpha system should need upgrade");
}

- (void)testStylesToUpgrade_WhenCachedNotInShared_ReturnsEmpty
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *cached = [self _alphaSystemInfo];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.custom" : cached}];
  NSDictionary *upgrades = [_styleLibrary stylesToUpgrade];
  XCTAssertEqual(upgrades.count, 0u, @"No upgrades when cached not in shared library");
}

#pragma mark - setStylesCachedInDocumentAlreadyInEngine Tests

- (void)testSetCachedStyles_WithNil_ClearsCache
{
  [self _registerAlphaSystem];
  // First cache a modified version
  DEStyledSystemInfo *modified = [[DEStyledSystemInfo alloc]
    initWithIdentifier:@"com.alpha.fds"
                  name:@"Alpha"
         colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
          typeKitModel:[[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile] modelWithVersion:99]];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : modified}];
  // Verify modified version is returned
  DEStyledSystemInfo *beforeClear = [_styleLibrary systemWithIdentifier:@"com.alpha.fds"];
  XCTAssertEqual(beforeClear.typeKitModel.version, 99u, @"Should return modified cached version");
  // Clear cache
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:nil];
  // Now should fall back to shared library version (version != 99)
  DEStyledSystemInfo *afterClear = [_styleLibrary systemWithIdentifier:@"com.alpha.fds"];
  XCTAssertNotEqual(
    afterClear.typeKitModel.version, 99u, @"After clearing cache, should return library version, not cached");
}

#pragma mark - ensureDesignSystemIsCached Tests

- (void)testEnsureCached_WhenNotCached_CachesFromLibrary
{
  [self _registerAlphaSystem];
  OCMExpect([_mockEngineBridge updateDesignSystemWithAddedSystems:[OCMArg isNotNil]
                                                   removedSystems:[OCMArg any]
                                                       completion:[OCMArg any]]);
  [_styleLibrary ensureDesignSystemIsCached:@"com.alpha.fds"];
  DEStyledSystemInfo *result = [_styleLibrary systemWithIdentifier:@"com.alpha.fds"];
  XCTAssertNotNil(result, @"System should be cached");
  OCMVerifyAll(_mockEngineBridge);
}

- (void)testEnsureCached_WhenAlreadyCached_DoesNotCallEngine
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *sys = [_sharedSystems styledSystemWithIdentifier:@"com.alpha.fds"];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : sys}];
  [[_mockEngineBridge reject] updateDesignSystemWithAddedSystems:[OCMArg any]
                                                  removedSystems:[OCMArg any]
                                                      completion:[OCMArg any]];
  [_styleLibrary ensureDesignSystemIsCached:@"com.alpha.fds"];
  OCMVerifyAll(_mockEngineBridge);
}

- (void)testEnsureCached_WhenNotInLibrary_DoesNothing
{
  [self _registerAlphaSystem];
  [[_mockEngineBridge reject] updateDesignSystemWithAddedSystems:[OCMArg any]
                                                  removedSystems:[OCMArg any]
                                                      completion:[OCMArg any]];
  [_styleLibrary ensureDesignSystemIsCached:@"com.nonexistent"];
  OCMVerifyAll(_mockEngineBridge);
}

#pragma mark - upgradeStyles Tests

- (void)testUpgradeStyles_CallsEngineWithAddedSystems
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *newSys = [self _alphaSystemInfo];
  OCMExpect([_mockEngineBridge updateDesignSystemWithAddedSystems:[OCMArg isNotNil]
                                                   removedSystems:[OCMArg any]
                                                       completion:[OCMArg any]]);
  [_styleLibrary upgradeStyles:@{@"com.alpha.fds" : newSys}];
  OCMVerifyAll(_mockEngineBridge);
}

- (void)testUpgradeStyles_RegistersUndo
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *newSys = [self _alphaSystemInfo];
  OCMExpect([_mockUndoManager registerUndoWithTarget:[OCMArg any] handler:[OCMArg any]]);
  [_styleLibrary upgradeStyles:@{@"com.alpha.fds" : newSys}];
  OCMVerifyAll(_mockUndoManager);
}

#pragma mark - textStylesForDesignSystem Tests

- (void)testTextStyles_FiltersForPlatform
{
  [self _registerAlphaSystem];
  NSArray<DETextStyleModel *> *styles = [_styleLibrary textStylesForDesignSystem:@"com.alpha.fds"
                                                                     forPlatform:@"iOS"];
  XCTAssertGreaterThan(styles.count, 0u, @"Should return text styles for iOS");
  for (DETextStyleModel *style in styles) {
    XCTAssertNotNil(style.platformStyles[@"iOS"], @"Each style should have iOS config");
  }
}

- (void)testTextStyles_WhenNoPlatformMatch_ReturnsEmpty
{
  [self _registerAlphaSystem];
  NSArray<DETextStyleModel *> *styles = [_styleLibrary textStylesForDesignSystem:@"com.alpha.fds"
                                                                     forPlatform:@"FakePlatform"];
  XCTAssertEqual(styles.count, 0u, @"Should return empty for non-existent platform");
}

- (void)testTextStyles_WhenInvalidSystem_ReturnsEmpty
{
  [self _registerAlphaSystem];
  NSArray<DETextStyleModel *> *styles = [_styleLibrary textStylesForDesignSystem:@"com.nonexistent" forPlatform:@"iOS"];
  XCTAssertEqual(styles.count, 0u, @"Should return empty for non-existent system");
}

#pragma mark - textStyleCategoriesForDesignSystem Tests

- (void)testTextStyleCategories_FiltersForPlatform
{
  [self _registerAlphaSystem];
  NSArray<DETextStyleCategory *> *cats = [_styleLibrary textStyleCategoriesForDesignSystem:@"com.alpha.fds"
                                                                               forPlatform:@"iOS"];
  XCTAssertGreaterThan(cats.count, 0u, @"Should return categories for iOS");
  for (DETextStyleCategory *cat in cats) {
    XCTAssertGreaterThan(cat.textStyles.count, 0u, @"Each category should have styles");
    for (DETextStyleModel *style in cat.textStyles) {
      XCTAssertNotNil(style.platformStyles[@"iOS"], @"Each style should have iOS config");
    }
  }
}

- (void)testTextStyleCategories_WhenNoPlatformMatch_ReturnsEmpty
{
  [self _registerAlphaSystem];
  NSArray<DETextStyleCategory *> *cats = [_styleLibrary textStyleCategoriesForDesignSystem:@"com.alpha.fds"
                                                                               forPlatform:@"FakePlatform"];
  XCTAssertEqual(cats.count, 0u, @"Should return empty for non-existent platform");
}

#pragma mark - textStyledSystemsforPlatform with cached overrides

- (void)testTextStyledSystems_CachedOverridesLibrary
{
  [self _registerAlphaSystem];
  DEStyledSystemInfo *cached = [[DEStyledSystemInfo alloc]
    initWithIdentifier:@"com.alpha.fds"
                  name:@"Alpha"
         colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
          typeKitModel:[[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile] modelWithVersion:99]];
  [_styleLibrary setStylesCachedInDocumentAlreadyInEngine:@{@"com.alpha.fds" : cached}];
  NSArray<DEStyledSystemInfo *> *systems = [_styleLibrary textStyledSystemsforPlatform:@"iOS"];
  BOOL foundCached = NO;
  for (DEStyledSystemInfo *sys in systems) {
    if ([sys.identifier isEqualToString:@"com.alpha.fds"]) {
      XCTAssertEqualObjects(sys, cached, @"Cached version should override library");
      foundCached = YES;
    }
  }
  XCTAssertTrue(foundCached, @"Cached system should appear in results");
}

#pragma mark - commonColorsForTextStyles edge cases

- (void)testCommonColors_WhenEmptyArray_ReturnsNil
{
  [self _registerAlphaSystem];
  NSArray *result = [_styleLibrary commonColorsForTextStyles:@[] inDesignSystem:@"com.alpha.fds" forPlatform:@"iOS"];
  XCTAssertNil(result, @"Empty text styles array should return nil");
}

- (void)testCommonColors_WhenInvalidTextStyle_ReturnsNil
{
  [self _registerAlphaSystem];
  NSArray *result = [_styleLibrary commonColorsForTextStyles:@[ @"com.nonexistent" ]
                                              inDesignSystem:@"com.alpha.fds"
                                                 forPlatform:@"iOS"];
  XCTAssertNil(result, @"Invalid text style should return nil");
}

@end
