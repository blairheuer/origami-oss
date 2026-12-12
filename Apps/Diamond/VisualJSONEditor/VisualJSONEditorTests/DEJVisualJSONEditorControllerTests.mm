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

#import "DEJOpaqueValueProvider.h"
#import "DEJVisualJSONEditorController.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Mock Opaque Value Provider

@interface DEJMockOpaqueValueProvider : NSObject <DEJOpaqueValueProvider>
@end

@implementation DEJMockOpaqueValueProvider

- (BOOL)canProvideDisplayForValue:(id)value
{
  return NO;
}

- (NSString *)displayLabelForValue:(id)value
{
  return @"Mock";
}

- (nullable NSString *)sfSymbolNameForValue:(id)value
{
  return nil;
}

- (nullable NSImage *)thumbnailForValue:(id)value
{
  return nil;
}

- (nullable NSImage *)fullImageForValue:(id)value
{
  return nil;
}

@end

#pragma mark - Tests

@interface DEJVisualJSONEditorControllerTests : XCTestCase
@end

@implementation DEJVisualJSONEditorControllerTests

- (void)testOpaqueValueProviderSetGetAndDefault
{
  DEJVisualJSONEditorController *controller = [[DEJVisualJSONEditorController alloc] init];
  XCTAssertNil(controller.opaqueValueProvider);

  DEJMockOpaqueValueProvider *providerA = [[DEJMockOpaqueValueProvider alloc] init];
  controller.opaqueValueProvider = providerA;
  XCTAssertEqual(controller.opaqueValueProvider, providerA);

  DEJMockOpaqueValueProvider *providerB = [[DEJMockOpaqueValueProvider alloc] init];
  controller.opaqueValueProvider = providerB;
  XCTAssertEqual(controller.opaqueValueProvider, providerB);

  controller.opaqueValueProvider = nil;
  XCTAssertNil(controller.opaqueValueProvider);
}

- (void)testOpaqueValueProviderIsWeak
{
  DEJVisualJSONEditorController *controller = [[DEJVisualJSONEditorController alloc] init];

  @autoreleasepool {
    DEJMockOpaqueValueProvider *provider = [[DEJMockOpaqueValueProvider alloc] init];
    controller.opaqueValueProvider = provider;
    XCTAssertNotNil(controller.opaqueValueProvider);
  }

  XCTAssertNil(controller.opaqueValueProvider);
}

@end

NS_ASSUME_NONNULL_END
