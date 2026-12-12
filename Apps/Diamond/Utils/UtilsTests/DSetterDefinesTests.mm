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

#import <string>

#import <XCTest/XCTest.h>

#import <Utils/DSetterDefines.h>

template <typename T> BOOL _DSetterReturnIfSameValueDoesReturn(T a, T b)
{
  __block BOOL didReturn = NO;
  void (^testValues)(void) = ^(void) {
    didReturn = YES;
    DSetterReturnIfSameValue(a, b);
    didReturn = NO;
  };
  testValues();
  return didReturn;
}

static BOOL _DSetterReturnIfEqualObjectsDoesReturn(id a, id b)
{
  __block BOOL didReturn = NO;
  void (^testValues)(void) = ^(void) {
    didReturn = YES;
    DSetterReturnIfEqualObjects(a, b);
    didReturn = NO;
  };
  testValues();
  return didReturn;
}

static BOOL _DSetterReturnIfEqualPointersDoesReturn(id a, id b)
{
  __block BOOL didReturn = NO;
  void (^testValues)(void) = ^(void) {
    didReturn = YES;
    DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(a, b);
    didReturn = NO;
  };
  testValues();
  return didReturn;
}

@interface DSetterDefinesTests : XCTestCase
@end

@implementation DSetterDefinesTests

- (void)test_DSetterReturnIfSameValue_float
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<float>(1., 1.));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<float>(1., 1.001));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<float>(1., 2.));
}

- (void)test_DSetterReturnIfSameValue_double
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<double>(1., 1.));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<double>(1., 1.001));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<double>(1., 2.));
}

- (void)test_DSetterReturnIfSameValue_CGFloat
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<CGFloat>(1., 1.));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<CGFloat>(1., 1.001));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<CGFloat>(1., 2.));
}

- (void)test_DSetterReturnIfSameValue_NSUInteger
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<NSUInteger>(1, 1));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<NSUInteger>(1, 2));
}

- (void)test_DSetterReturnIfSameValue_NSInteger
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<NSInteger>(1, 1));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<NSInteger>(1, 2));
}

- (void)test_DSetterReturnIfSameValue_string
{
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<std::string>("hello", "hello"));
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<std::string>("hello", "goodbye"));
}

- (void)test_DSetterReturnIfSameValue_NSObject
{
  // Note: Do not use NSNumber directly to test this since some NSNumber values actually
  // reuse common objects and will be pointer equal even if you construct them separately!
  // Use a runtime instance rather than an @[...] constant literal: -fobjc-constant-literals gives
  // constant literals no stable pointer identity, so even aliasing one is not reliably pointer-equal.
  auto *const objA1 = [NSArray arrayWithObject:@1];
  auto *const objA2 = objA1;
  auto *const objB = @[ @2 ];
  XCTAssertTrue(_DSetterReturnIfSameValueDoesReturn<id>(objA1, objA2)); // Pointer equality
  XCTAssertFalse(_DSetterReturnIfSameValueDoesReturn<id>(objA1, objB)); // Pointer equality
}

#pragma mark - DSetterReturnIfEqualObjects

- (void)test_DSetterReturnIfEqualObjects_NSArray
{
  // Note: Do not use NSNumber directly to test this since some NSNumber values actually
  // reuse common objects and will be pointer equal even if you construct them separately!
  auto *const objA1 = @[ @1 ];
  auto *const objA2 = @[ @1 ];
  auto *const objB = @[ @2 ];
  XCTAssertTrue(_DSetterReturnIfEqualObjectsDoesReturn(objA1, objA2)); // isEqual: equality
  XCTAssertFalse(_DSetterReturnIfEqualObjectsDoesReturn(objA1, objB)); // isEqual: equality
}

- (void)test_DSetterReturnIfEqualObjects_nil
{
  auto *const objA = @[ @1 ];
  XCTAssertTrue(_DSetterReturnIfEqualObjectsDoesReturn(nil, nil)); // isEqual: equality
  XCTAssertFalse(_DSetterReturnIfEqualObjectsDoesReturn(objA, nil)); // isEqual: equality
  XCTAssertFalse(_DSetterReturnIfEqualObjectsDoesReturn(nil, objA)); // isEqual: equality
}

#pragma mark - DSetterReturnIfEqualPointers

- (void)test_DSetterReturnIfEqualPointers_NSArray
{
  // Note: Do not use NSNumber directly to test this since some NSNumber values actually
  // reuse common objects and will be pointer equal even if you construct them separately!
  // -fobjc-constant-literals gives @[...] constant literals no stable pointer identity (the compiler
  // may rematerialize a distinct constant object at each use), so build runtime instances to get
  // stable pointers for the equal-pointer and equal-value-but-different-pointer paths.
  auto *const objA1 = [NSArray arrayWithObject:@1];
  auto *const objA2 = [NSArray arrayWithObject:@1];
  auto *const objA3 = objA1;
  auto *const objB = @[ @2 ];

  XCTAssertFalse(_DSetterReturnIfEqualPointersDoesReturn(objA1, objA2)); // Pointer equality
  XCTAssertTrue(_DSetterReturnIfEqualPointersDoesReturn(objA1, objA3)); // Pointer equality
  XCTAssertFalse(_DSetterReturnIfEqualPointersDoesReturn(objA1, objB)); // Pointer equality
}

@end
