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

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <EditorLib/DEComponentPublishingCollectionViewItem.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESystemPublishingComponentsViewController.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>

#pragma mark - Test Class

@interface DESystemPublishingComponentsViewControllerTests : XCTestCase
@end

@implementation DESystemPublishingComponentsViewControllerTests {
  id _mockDelegate;
  id _mockModelController;
  id _mockComposition;
}

- (void)setUp
{
  [super setUp];
  _mockDelegate = OCMProtocolMock(@protocol(DESystemPublishingWizardStepDelegate));
  _mockModelController = OCMClassMock([DEModelController class]);
  _mockComposition = OCMClassMock([DEComposition class]);
  OCMStub([_mockModelController composition]).andReturn(_mockComposition);
}

- (void)tearDown
{
  [_mockComposition stopMocking];
  [_mockModelController stopMocking];
  [_mockDelegate stopMocking];
  [super tearDown];
}

- (DEComponent *)_mockComponentWithName:(NSString *)name prototype:(NSString *)proto isVirtual:(BOOL)isVirtual
{
  id mock = OCMClassMock([DEComponent class]);
  OCMStub([mock name]).andReturn(name);
  OCMStub([mock prototype]).andReturn(proto);
  OCMStub([mock isVirtualLayer]).andReturn(isVirtual);
  return mock;
}

#pragma mark - hasValidContent

- (void)testHasValidContent_WhenNoComponents_ReturnsFalse
{
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet set]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(nil);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  XCTAssertFalse([vc hasValidContent], @"hasValidContent should be NO when no components are selected");
}

- (void)testHasValidContent_WhenComponentsSelected_ReturnsTrue
{
  DEComponent *comp = [self _mockComponentWithName:@"Rect" prototype:@"proto.rect" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:comp]);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.rect"]).andReturn(comp);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ comp ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:YES];
  XCTAssertTrue([vc hasValidContent], @"hasValidContent should be YES when components are selected");
  [sysInfo stopMocking];
}

#pragma mark - stepSubtitleCompleted

- (void)testStepSubtitleCompleted_WhenEmpty_ReturnsSelectComponents
{
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet set]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(nil);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  NSString *subtitle = [vc stepSubtitleCompleted];
  // When no components are selected, the subtitle should not contain a numeric count
  NSRange digitRange = [subtitle rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]];
  XCTAssertEqual(digitRange.location,
                 NSNotFound,
                 @"Subtitle should not contain a count when no components selected, got: %@",
                 subtitle);
}

- (void)testStepSubtitleCompleted_WhenOneComponent_ContainsCount
{
  DEComponent *comp = [self _mockComponentWithName:@"Btn" prototype:@"proto.btn" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:comp]);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.btn"]).andReturn(comp);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ comp ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  NSString *subtitle = [vc stepSubtitleCompleted];
  XCTAssertTrue([subtitle containsString:@"1"], @"Subtitle should contain count 1, got: %@", subtitle);
  [sysInfo stopMocking];
}

- (void)testStepSubtitleCompleted_WhenMultiple_ContainsCount
{
  DEComponent *c1 = [self _mockComponentWithName:@"A" prototype:@"proto.a" isVirtual:NO];
  DEComponent *c2 = [self _mockComponentWithName:@"B" prototype:@"proto.b" isVirtual:NO];
  NSSet *comps = [NSSet setWithObjects:c1, c2, nil];
  OCMStub([_mockComposition documentComponents]).andReturn(comps);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.a"]).andReturn(c1);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.b"]).andReturn(c2);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  NSArray *componentsArr = @[ c1, c2 ];
  OCMStub([sysInfo components]).andReturn(componentsArr);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:YES];
  NSString *subtitle = [vc stepSubtitleCompleted];
  XCTAssertTrue([subtitle containsString:@"2"], @"Subtitle should contain count 2, got: %@", subtitle);
  [sysInfo stopMocking];
}

#pragma mark - Init filtering

- (void)testInit_FiltersOutVirtualLayers
{
  DEComponent *real = [self _mockComponentWithName:@"Real" prototype:@"proto.real" isVirtual:NO];
  DEComponent *virt = [self _mockComponentWithName:@"Virt" prototype:@"proto.virt" isVirtual:YES];
  NSSet *docComps = [NSSet setWithObjects:real, virt, nil];
  OCMStub([_mockComposition documentComponents]).andReturn(docComps);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.real"]).andReturn(real);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ real ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  XCTAssertTrue([vc hasValidContent], @"Should have valid content with one real component");
  NSString *subtitle = [vc stepSubtitleCompleted];
  XCTAssertTrue([subtitle containsString:@"1"], @"Only 1 non-virtual component should be selected, got: %@", subtitle);
  [sysInfo stopMocking];
}

- (void)testInit_UnmatchedPrototype_NoSelection
{
  DEComponent *doc = [self _mockComponentWithName:@"Doc" prototype:@"proto.doc" isVirtual:NO];
  DEComponent *sys = [self _mockComponentWithName:@"Sys" prototype:@"proto.missing" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:doc]);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.missing"]).andReturn(nil);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ sys ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  XCTAssertFalse([vc hasValidContent], @"No valid content when prototypes do not match document components");
  [sysInfo stopMocking];
}

#pragma mark - formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel

- (void)testFormatContent_CallsWithComponentsOnModel
{
  DEComponent *comp = [self _mockComponentWithName:@"Card" prototype:@"proto.card" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:comp]);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.card"]).andReturn(comp);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ comp ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  id resultModel = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo withComponents:[OCMArg any]]).andReturn(resultModel);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  DEComponentPublishingSystemInfoModel *result =
    [vc formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:sysInfo];
  XCTAssertNotNil(result, @"Should return a non-nil model");
  OCMVerify([sysInfo withComponents:[OCMArg any]]);
  [sysInfo stopMocking];
  [resultModel stopMocking];
}

#pragma mark - checkboxChanged:forItem:

- (void)testCheckboxChanged_WhenSelected_AddsToSelectedAndNotifiesDelegate
{
  DEComponent *comp = [self _mockComponentWithName:@"Rect" prototype:@"proto.rect" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:comp]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(nil);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  // Initially no components selected (systemInfoModel is nil)
  XCTAssertFalse([vc hasValidContent], @"Should start with no valid content");

  // Select the component via checkbox
  id<DEComponentPublishingCollectionViewItemDelegate> delegate =
    DESafeCastToProtocol(vc, DEComponentPublishingCollectionViewItemDelegate);
  [delegate checkboxChanged:YES forItem:comp];

  XCTAssertTrue([vc hasValidContent], @"Should have valid content after selecting a component");
  OCMVerify([_mockDelegate stepViewController:vc wantsToToggleActionButtonState:YES]);
}

- (void)testCheckboxChanged_WhenDeselected_RemovesFromSelectedAndNotifiesDelegate
{
  DEComponent *comp = [self _mockComponentWithName:@"Rect" prototype:@"proto.rect" isVirtual:NO];
  OCMStub([_mockComposition documentComponents]).andReturn([NSSet setWithObject:comp]);
  OCMStub([_mockComposition documentComponentWithPrototype:@"proto.rect"]).andReturn(comp);
  id sysInfo = OCMClassMock([DEComponentPublishingSystemInfoModel class]);
  OCMStub([sysInfo components]).andReturn(@[ comp ]);
  OCMStub([_mockModelController systemInfoModel]).andReturn(sysInfo);
  DESystemPublishingComponentsViewController *vc =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:_mockDelegate
                                                         modelController:_mockModelController
                                                             isNewSystem:NO];
  // Initially one component selected
  XCTAssertTrue([vc hasValidContent], @"Should start with valid content");

  // Deselect the component via checkbox
  id<DEComponentPublishingCollectionViewItemDelegate> delegate =
    DESafeCastToProtocol(vc, DEComponentPublishingCollectionViewItemDelegate);
  [delegate checkboxChanged:NO forItem:comp];

  XCTAssertFalse([vc hasValidContent], @"Should have no valid content after deselecting");
  OCMVerify([_mockDelegate stepViewController:vc wantsToToggleActionButtonState:NO]);
  [sysInfo stopMocking];
}

@end
