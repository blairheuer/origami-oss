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

#import <Utils/DJSONCompatible.h>

NS_ASSUME_NONNULL_BEGIN

static NSError *_jsonError(void)
{
  return [[NSError alloc] initWithDomain:@"DJSONCompatibleTestsError" code:1 userInfo:nil];
}

/// Helper class that conforms to DJSONCompatible.
/// Will return error for methods if the count is zero.
@interface _TestJSONCompatibleObj : NSObject <DJSONCompatible>
+ (nullable instancetype)newWithName:(NSString *)name count:(NSUInteger)count;
@property (nonatomic, readonly, strong) NSString *name;
@property (nonatomic, readonly, assign) NSUInteger count;
@end

@implementation _TestJSONCompatibleObj

+ (nullable instancetype)newWithName:(NSString *)name count:(NSUInteger)count
{
  _TestJSONCompatibleObj *const obj = [[self class] new];
  if (obj) {
    obj->_name = name;
    obj->_count = count;
  }
  return obj;
}

+ (nullable instancetype)fromJSON:(JSONObj *)json withError:(NSError **)error
{
  const NSUInteger count = [json[@"count"] unsignedIntegerValue];
  NSString *const name = json[@"name"];
  if (count == 0 || name.length == 0) {
    if (error) {
      *error = _jsonError();
    }
    return nil;
  }
  return [self newWithName:name count:count];
}

- (nullable JSONObj *)toJSONWithError:(NSError **)error
{
  if (self.count == 0) {
    if (error) {
      *error = _jsonError();
    }
    return nil;
  }
  return @{
    @"name" : self.name,
    @"count" : @(self.count),
  };
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [object isEqualToTestJSONCompatibleObj:self];
}

- (BOOL)isEqualToTestJSONCompatibleObj:(_TestJSONCompatibleObj *)other
{
  if (other == self) {
    return YES;
  }

  return [other.name isEqualToString:self.name] && other.count == self.count;
}

@end

NS_ASSUME_NONNULL_END

@interface DJSONCompatibleTests : XCTestCase
@end

@implementation DJSONCompatibleTests

- (void)testToFromJSON
{
  NSMutableArray<_TestJSONCompatibleObj *> *classObjArr = [NSMutableArray new];
  NSMutableArray<JSONObj *> *jsonObjArr = [NSMutableArray new];

  {
    // Test object with one set of values
    NSString *const name = @"Hello";
    const NSUInteger count = 1234;

    _TestJSONCompatibleObj *const classObj = [_TestJSONCompatibleObj newWithName:name count:count];
    JSONObj *const jsonObj = @{
      @"name" : name,
      @"count" : @(count),
    };

    NSError *fromJSONError = nil;
    XCTAssertEqualObjects(classObj, [_TestJSONCompatibleObj fromJSON:jsonObj withError:&fromJSONError]);
    XCTAssertNil(fromJSONError);

    NSError *toJSONError = nil;
    XCTAssertEqualObjects(jsonObj, [classObj toJSONWithError:&toJSONError]);
    XCTAssertNil(toJSONError);

    [classObjArr addObject:classObj];
    [jsonObjArr addObject:jsonObj];
  }

  {
    // Test object with another set of values
    NSString *const name = @"Goodbye";
    const NSUInteger count = 5678;

    _TestJSONCompatibleObj *const classObj = [_TestJSONCompatibleObj newWithName:name count:count];
    JSONObj *const jsonObj = @{
      @"name" : name,
      @"count" : @(count),
    };

    NSError *fromJSONError = nil;
    XCTAssertEqualObjects(classObj, [_TestJSONCompatibleObj fromJSON:jsonObj withError:&fromJSONError]);
    XCTAssertNil(fromJSONError);

    NSError *toJSONError = nil;
    XCTAssertEqualObjects(jsonObj, [classObj toJSONWithError:&toJSONError]);
    XCTAssertNil(toJSONError);

    [classObjArr addObject:classObj];
    [jsonObjArr addObject:jsonObj];
  }

  {
    // Test array conversions
    NSError *toObjectsError = nil;
    XCTAssertEqualObjects(classObjArr,
                          DJSONArrayToObjects(jsonObjArr, [_TestJSONCompatibleObj class], &toObjectsError));
    XCTAssertNil(toObjectsError);
    NSError *fromObjectsError = nil;
    XCTAssertEqualObjects(jsonObjArr, DJSONArrayFromObjects(classObjArr, &fromObjectsError));
    XCTAssertNil(fromObjectsError);
  }
}

- (void)testToFromJSONError
{
  NSString *const name = @"Error";
  // NOTE: Setting this to 0 triggers a fake error from our test class.
  const NSUInteger count = 0;

  _TestJSONCompatibleObj *const classObj = [_TestJSONCompatibleObj newWithName:name count:count];
  JSONObj *const jsonObj = @{
    @"name" : name,
    @"count" : @(count),
  };

  NSError *fromJSONError = nil;
  XCTAssertNil([_TestJSONCompatibleObj fromJSON:jsonObj withError:&fromJSONError]);
  XCTAssertNotNil(fromJSONError);

  NSError *toJSONError = nil;
  XCTAssertNil([classObj toJSONWithError:&toJSONError]);
  XCTAssertNotNil(toJSONError);

  NSError *toObjectsError = nil;
  XCTAssertNil(DJSONArrayToObjects(@[ jsonObj ], [_TestJSONCompatibleObj class], &toObjectsError));
  XCTAssertNotNil(toObjectsError);

  NSError *fromObjectsError = nil;
  XCTAssertNil(DJSONArrayFromObjects(@[ classObj ], &fromObjectsError));
  XCTAssertNotNil(fromObjectsError);
}

@end
