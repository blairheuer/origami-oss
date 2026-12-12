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

#import <ComponentInfoLib/DEComponentPopoverPortSection.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEComponentDetailAction.h>

#pragma mark - Test Class

@interface DEComponentPopoverPortSectionTests : XCTestCase
@end

@implementation DEComponentPopoverPortSectionTests

#pragma mark - Helpers

- (DEPortModel *)_portWithName:(NSString *)name
                    identifier:(DEIdentifier)identifier
                    editorData:(DEPortEditorData *)editorData
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:identifier
                                       tag:1
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:editorData
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEPortModel *)_portWithName:(NSString *)name identifier:(DEIdentifier)identifier
{
  return [self _portWithName:name identifier:identifier editorData:[DEPortEditorData defaultEditorData]];
}

- (DEPortModel *)_portWithName:(NSString *)name identifier:(DEIdentifier)identifier category:(NSString *)category
{
  DEPortEditorData *ed = [[DEPortEditorData defaultEditorData] withCategory:category];
  return [self _portWithName:name identifier:identifier editorData:ed];
}

- (DEPortModel *)_globalVariableProxyPort
{
  DEPortEditorData *ed = [[DEPortEditorData defaultEditorData] withGlobalVariableProxy:YES];
  return [self _portWithName:@"Proxy" identifier:900 editorData:ed];
}

- (DEComponentPopoverPortSection *)_sectionWithPorts:(NSArray<DEPortModel *> *)ports surfacePortCategories:(BOOL)surface
{
  return [[DEComponentPopoverPortSection alloc] initWithTitle:@"Inputs"
                                                      isInput:YES
                                                        ports:ports
                                              defaultPortName:@"Port"
                                        surfacePortCategories:surface];
}

#pragma mark - Init — Property Assignment

- (void)testInit_SetsPropertiesCorrectly
{
  DEPortModel *port = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [[DEComponentPopoverPortSection alloc] initWithTitle:@"MyTitle"
                                                                                        isInput:YES
                                                                                          ports:@[ port ]
                                                                                defaultPortName:@"DefaultName"
                                                                          surfacePortCategories:NO];

  XCTAssertEqualObjects(section.sectionTitle, @"MyTitle", @"Title should match init param");
  XCTAssertEqualObjects(section.sectionIdentifier, @"MyTitle", @"Identifier should equal title");
  XCTAssertTrue(section.isInput, @"isInput should be YES");
  XCTAssertEqualObjects(section.defaultPortName, @"DefaultName", @"defaultPortName should match");
  XCTAssertFalse(section.surfacePortCategories, @"surfacePortCategories should be NO");
  XCTAssertEqual(section.ports.count, 1u, @"ports array should contain the input port");
  XCTAssertEqualObjects(section.defaultItemName, @"DefaultName", @"defaultItemName delegates to defaultPortName");
}

#pragma mark - Init — Global Variable Proxy Filtering

- (void)testInit_FiltersOutGlobalVariableProxyPorts
{
  DEPortModel *normalPort = [self _portWithName:@"Normal" identifier:1];
  DEPortModel *proxyPort = [self _globalVariableProxyPort];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ normalPort, proxyPort ] surfacePortCategories:NO];

  XCTAssertEqual([section numberOfRowsInSection], 1u, @"Global variable proxy ports should be excluded from rows");
}

- (void)testInit_AllProxyPorts_YieldsZeroRows
{
  DEPortModel *proxy = [self _globalVariableProxyPort];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ proxy ] surfacePortCategories:NO];

  XCTAssertEqual([section numberOfRowsInSection], 0u, @"Section with only proxy ports should have zero rows");
}

#pragma mark - Init — Category Grouping

- (void)testInit_WithoutSurfaceCategories_AllPortsGoToDefaultCategory
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1 category:@"Cat1"];
  DEPortModel *p2 = [self _portWithName:@"B" identifier:2 category:@"Cat2"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1, p2 ] surfacePortCategories:NO];

  XCTAssertEqual(section.categories.count, 0u, @"Without surfacePortCategories, no named categories should exist");
  XCTAssertTrue([section defaultCategoryExists], @"All ports should be in the default category");
  XCTAssertEqual(
    [section numberOfRowsInSection], 2u, @"Both ports should appear as rows in the single default category");
}

- (void)testInit_WithSurfaceCategories_GroupsPortsByCategory
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1 category:@"Alpha"];
  DEPortModel *p2 = [self _portWithName:@"B" identifier:2 category:@"Beta"];
  DEPortModel *p3 = [self _portWithName:@"C" identifier:3 category:@"Alpha"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1, p2, p3 ] surfacePortCategories:YES];

  NSArray<NSString *> *cats = section.categories;
  XCTAssertEqual(cats.count, 2u, @"Should have two named categories: Alpha and Beta");
  XCTAssertTrue([cats containsObject:@"Alpha"], @"Alpha category should be present");
  XCTAssertTrue([cats containsObject:@"Beta"], @"Beta category should be present");
}

- (void)testInit_PortsWithoutCategory_GoToDefaultWhenSurfacing
{
  DEPortModel *noCat = [self _portWithName:@"NoCat" identifier:1];
  DEPortModel *withCat = [self _portWithName:@"WithCat" identifier:2 category:@"Custom"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ noCat, withCat ] surfacePortCategories:YES];

  XCTAssertTrue([section defaultCategoryExists], @"Port without category should create default category");
  NSArray<NSString *> *cats = section.categories;
  XCTAssertEqual(cats.count, 1u, @"Only the Custom category should be in named categories");
  XCTAssertEqualObjects(cats.firstObject, @"Custom", @"Named category should be Custom");
}

#pragma mark - defaultCategoryExists

- (void)testDefaultCategoryExists_WhenAllPortsHaveCategories_ReturnsFalse
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1 category:@"Cat1"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1 ] surfacePortCategories:YES];

  XCTAssertFalse([section defaultCategoryExists],
                 @"When all ports have categories and surfacing is on, no default category");
}

#pragma mark - categories — Excludes Default

- (void)testCategories_ExcludesDefaultCategory
{
  DEPortModel *noCat = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ noCat ] surfacePortCategories:NO];

  XCTAssertEqual(section.categories.count, 0u, @"Default/General category should not appear in categories list");
}

#pragma mark - uniqueNameForCategory

- (void)testUniqueNameForCategory_WhenNoConflict_ReturnsNewCategory
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1 category:@"Existing"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:YES];

  XCTAssertEqualObjects(
    [section uniqueNameForCategory], @"New Category", @"Should return base name when no conflict exists");
}

- (void)testUniqueNameForCategory_WhenConflictExists_ReturnsDedupedName
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1 category:@"New Category"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:YES];

  XCTAssertEqualObjects([section uniqueNameForCategory], @"New Category (1)", @"Should deduplicate with (1) suffix");
}

#pragma mark - numberOfRowsInSection

- (void)testNumberOfRows_WithSurfaceCategories_ReturnsCategorySectionCount
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1 category:@"C1"];
  DEPortModel *p2 = [self _portWithName:@"B" identifier:2 category:@"C2"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1, p2 ] surfacePortCategories:YES];

  XCTAssertEqual([section numberOfRowsInSection], 2u, @"With surfacing, rows = number of category sections");
}

- (void)testNumberOfRows_WithoutSurfaceCategories_ReturnsPortCount
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1];
  DEPortModel *p2 = [self _portWithName:@"B" identifier:2];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1, p2 ] surfacePortCategories:NO];

  XCTAssertEqual([section numberOfRowsInSection], 2u, @"Without surfacing, rows = port count in default category");
}

#pragma mark - titleForRowAtIndex

- (void)testTitleForRow_WithSurfaceCategories_ReturnsCategoryTitle
{
  DEPortModel *p1 = [self _portWithName:@"A" identifier:1 category:@"MyCat"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p1 ] surfacePortCategories:YES];

  NSString *title = [section titleForRowAtIndex:0];
  XCTAssertEqualObjects(title, @"MyCat", @"With surfacing, row title should be the category name");
}

#pragma mark - identifierForRowAtIndex

- (void)testIdentifierForRow_WithoutSurfaceCategories_ReturnsPortIdentifier
{
  DEPortModel *p = [self _portWithName:@"A" identifier:42];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:NO];

  XCTAssertEqual([section identifierForRowAtIndex:0], 42u, @"Should return the port's identifier");
}

- (void)testIdentifierForRow_WithSurfaceCategories_ReturnsInvalid
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1 category:@"Cat"];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:YES];

  XCTAssertEqual([section identifierForRowAtIndex:0],
                 DEIdentifierInvalid,
                 @"Should return DEIdentifierInvalid when surfacing categories");
}

#pragma mark - representedObjectForRowAtIndex

- (void)testRepresentedObject_WithoutSurfacing_ReturnsPort
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:NO];

  id obj = [section representedObjectForRowAtIndex:0];
  XCTAssertEqualObjects(obj, p, @"Should return the port model directly");
}

#pragma mark - actionForSection

- (void)testActionForSection_ReturnsAddPortAction
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:NO];

  DEComponentDetailAction *action = [section actionForSection];
  XCTAssertNotNil(action, @"Section action should not be nil");
  XCTAssertEqualObjects(action.identifier, @"add-port", @"Section action should use add-port identifier");
  XCTAssertFalse(action.showOnlyOnHover, @"Section action should always be visible");
}

#pragma mark - actionForRowAtIndex

- (void)testActionForRow_ReturnsDeleteAction
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:NO];

  DEComponentDetailAction *action = [section actionForRowAtIndex:0];
  XCTAssertNotNil(action, @"Row action should not be nil");
  XCTAssertEqualObjects(action.identifier, @"delete-port", @"Row action should use delete-port identifier");
  XCTAssertTrue(action.showOnlyOnHover, @"Row action should only show on hover");
}

#pragma mark - altActionForRowAtIndex

- (void)testAltActionForRow_ReturnsDuplicateDeleteMenuAction
{
  DEPortModel *p = [self _portWithName:@"A" identifier:1];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ p ] surfacePortCategories:NO];

  DEComponentDetailAction *action = [section altActionForRowAtIndex:0];
  XCTAssertNotNil(action, @"Alt action should not be nil");
  XCTAssertEqualObjects(
    action.identifier, @"duplicate-delete-menu", @"Alt action should use duplicate-delete-menu identifier");
  XCTAssertTrue(action.showOnlyOnHover, @"Alt action should only show on hover");
}

#pragma mark - Sorting — General Category First

- (void)testInit_SortsGeneralCategoryFirst
{
  DEPortModel *catPort = [self _portWithName:@"A" identifier:1 category:@"Zebra"];
  DEPortModel *noCatPort = [self _portWithName:@"B" identifier:2];
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[ catPort, noCatPort ] surfacePortCategories:YES];

  NSString *firstTitle = [section titleForRowAtIndex:0];
  XCTAssertEqualObjects(firstTitle, @"General", @"General/default category should always sort first");
}

#pragma mark - Empty Ports

- (void)testInit_WithEmptyPorts_HasZeroRows
{
  DEComponentPopoverPortSection *section = [self _sectionWithPorts:@[] surfacePortCategories:NO];

  XCTAssertEqual([section numberOfRowsInSection], 0u, @"Empty ports array should yield zero rows");
}

@end
