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

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DESafeAccessTestProtocol <NSObject>
@end

@protocol DESafeAccessOtherTestProtocol <NSObject>
@end

@interface DESafeAccessTestObject : NSObject <DESafeAccessTestProtocol>
@end

@implementation DESafeAccessTestObject
@end

@interface DESafeAccessTestSubclass : DESafeAccessTestObject
@end

@implementation DESafeAccessTestSubclass
@end

@interface DESafeAccessOtherTestObject : NSObject <DESafeAccessOtherTestProtocol>
@end

@implementation DESafeAccessOtherTestObject
@end

@interface DESafeAccessTests : XCTestCase
@end

@implementation DESafeAccessTests

- (void)testSafeCastToClass
{
  DESafeAccessTestObject *object = [DESafeAccessTestObject new];
  DESafeAccessTestSubclass *subclass = [DESafeAccessTestSubclass new];
  DESafeAccessOtherTestObject *otherObject = [DESafeAccessOtherTestObject new];

  XCTAssertEqual(DESafeCastToClass(object, DESafeAccessTestObject), object);
  XCTAssertEqual(DESafeCastToClass(subclass, DESafeAccessTestObject), subclass);
  XCTAssertNil(DESafeCastToClass(otherObject, DESafeAccessTestObject));
  XCTAssertNil(DESafeCastToClass(nil, DESafeAccessTestObject));
}

- (void)testSafeCastToProtocol
{
  DESafeAccessTestObject *object = [DESafeAccessTestObject new];
  DESafeAccessTestSubclass *subclass = [DESafeAccessTestSubclass new];
  DESafeAccessOtherTestObject *otherObject = [DESafeAccessOtherTestObject new];

  XCTAssertEqual(DESafeCastToProtocol(object, DESafeAccessTestProtocol), object);
  XCTAssertEqual(DESafeCastToProtocol(subclass, DESafeAccessTestProtocol), subclass);
  XCTAssertNil(DESafeCastToProtocol(otherObject, DESafeAccessTestProtocol));
  XCTAssertNil(DESafeCastToProtocol(nil, DESafeAccessTestProtocol));
}

- (void)testSafeCastToClassAndProtocol
{
  DESafeAccessTestObject *object = [DESafeAccessTestObject new];
  DESafeAccessOtherTestObject *otherObject = [DESafeAccessOtherTestObject new];

  XCTAssertEqual(DESafeCastToClassAndProtocol(object, DESafeAccessTestObject, DESafeAccessTestProtocol), object);
  XCTAssertNil(DESafeCastToClassAndProtocol(object, DESafeAccessTestObject, DESafeAccessOtherTestProtocol));
  XCTAssertNil(DESafeCastToClassAndProtocol(otherObject, DESafeAccessTestObject, DESafeAccessOtherTestProtocol));
  XCTAssertNil(DESafeCastToClassAndProtocol(nil, DESafeAccessTestObject, DESafeAccessTestProtocol));
}

- (void)testSafeCastEvaluatesValueOnce
{
  DESafeAccessTestObject *object = [DESafeAccessTestObject new];
  __block NSUInteger evaluationCount = 0;
  id (^provideObject)(void) = ^id {
    evaluationCount++;
    return object;
  };

  XCTAssertEqual(DESafeCastToClass(provideObject(), DESafeAccessTestObject), object);
  XCTAssertEqual(evaluationCount, 1);

  evaluationCount = 0;
  XCTAssertEqual(DESafeCastToProtocol(provideObject(), DESafeAccessTestProtocol), object);
  XCTAssertEqual(evaluationCount, 1);

  evaluationCount = 0;
  XCTAssertEqual(DESafeCastToClassAndProtocol(provideObject(), DESafeAccessTestObject, DESafeAccessTestProtocol),
                 object);
  XCTAssertEqual(evaluationCount, 1);
}

- (void)testSafeCallBlockSupportsCurrentArities
{
  __block NSUInteger invocationCount = 0;
  __block NSArray<NSNumber *> *receivedArguments = nil;
  void (^zeroArguments)(void) = ^{
    invocationCount++;
  };
  void (^oneArgument)(NSUInteger) = ^(NSUInteger value) {
    invocationCount += value;
  };
  void (^twoArguments)(NSUInteger, NSUInteger) = ^(NSUInteger first, NSUInteger second) {
    invocationCount += first + second;
  };
  void (^threeArguments)(NSUInteger, NSUInteger, NSUInteger) =
    ^(NSUInteger first, NSUInteger second, NSUInteger third) {
      invocationCount += first + second + third;
    };
  void (^fourArguments)(NSUInteger, NSUInteger, NSUInteger, NSUInteger) =
    ^(NSUInteger first, NSUInteger second, NSUInteger third, NSUInteger fourth) {
      invocationCount += first + second + third + fourth;
    };
  void (^fiveArguments)(NSUInteger, NSUInteger, NSUInteger, NSUInteger, NSUInteger) =
    ^(NSUInteger first, NSUInteger second, NSUInteger third, NSUInteger fourth, NSUInteger fifth) {
      invocationCount += first + second + third + fourth + fifth;
      receivedArguments = @[ @(first), @(second), @(third), @(fourth), @(fifth) ];
    };

  void (^nilZeroArguments)(void) = nil;
  void (^nilOneArgument)(NSUInteger) = nil;
  void (^nilTwoArguments)(NSUInteger, NSUInteger) = nil;
  void (^nilThreeArguments)(NSUInteger, NSUInteger, NSUInteger) = nil;
  void (^nilFourArguments)(NSUInteger, NSUInteger, NSUInteger, NSUInteger) = nil;
  void (^nilFiveArguments)(NSUInteger, NSUInteger, NSUInteger, NSUInteger, NSUInteger) = nil;

  DESafeCallBlock(zeroArguments);
  DESafeCallBlock(oneArgument, 1);
  DESafeCallBlock(twoArguments, 1, 2);
  DESafeCallBlock(threeArguments, 1, 2, 3);
  DESafeCallBlock(fourArguments, 1, 2, 3, 4);
  DESafeCallBlock(fiveArguments, 1, 2, 3, 4, 5);
  DESafeCallBlock(nilZeroArguments);
  DESafeCallBlock(nilOneArgument, 1);
  DESafeCallBlock(nilTwoArguments, 1, 2);
  DESafeCallBlock(nilThreeArguments, 1, 2, 3);
  DESafeCallBlock(nilFourArguments, 1, 2, 3, 4);
  DESafeCallBlock(nilFiveArguments, 1, 2, 3, 4, 5);

  XCTAssertEqual(invocationCount, 36);
  XCTAssertEqualObjects(receivedArguments, (@[ @1, @2, @3, @4, @5 ]));
}

- (void)testSafeCallBlockEvaluatesBlockOnce
{
  typedef void (^TestBlock)(void);

  __block NSUInteger blockEvaluationCount = 0;
  __block NSUInteger invocationCount = 0;
  TestBlock block = ^{
    invocationCount++;
  };
  TestBlock (^provideBlock)(void) = ^TestBlock {
    blockEvaluationCount++;
    return block;
  };

  DESafeCallBlock(provideBlock());

  XCTAssertEqual(blockEvaluationCount, 1);
  XCTAssertEqual(invocationCount, 1);
}

- (void)testSafeCallBlockDoesNotEvaluateArgumentsForNilBlock
{
  __block NSUInteger argumentEvaluationCount = 0;
  NSUInteger (^provideArgument)(void) = ^NSUInteger {
    argumentEvaluationCount++;
    return 1;
  };
  void (^block)(NSUInteger) = nil;

  DESafeCallBlock(block, provideArgument());

  XCTAssertEqual(argumentEvaluationCount, 0);
}

@end

NS_ASSUME_NONNULL_END
