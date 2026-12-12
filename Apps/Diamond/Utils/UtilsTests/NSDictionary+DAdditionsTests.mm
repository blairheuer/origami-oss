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

#import <Utils/NSDictionary+DAdditions.h>

@interface DepObject : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSArray<NSString *> *children;

+ (instancetype)depObjectWithIdentifier:(NSString *)identifier children:(NSArray<NSString *> *)children;

@end

@implementation DepObject

+ (instancetype)depObjectWithIdentifier:(NSString *)identifier children:(NSArray<NSString *> *)children
{
  DepObject *object = [[self alloc] init];
  if (!object) {
    return nil;
  }

  object->_identifier = identifier;
  object->_children = [children copy];

  return object;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@", _identifier];
}

@end

@interface NSDictionaryDAdditionsTests : XCTestCase

@end

@implementation NSDictionaryDAdditionsTests

- (void)test_dependencyOrder_singleObject
{
  DepObject *c = [DepObject depObjectWithIdentifier:@"C" children:@[]];

  NSDictionary<NSString *, DepObject *> *dict = @{@"C" : c};

  NSArray<NSString *> *orderedKeys = [dict orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DepObject *v) {
    return v.children;
  }];

  NSArray<NSString *> *expected = @[ @"C" ];
  XCTAssertEqualObjects(orderedKeys, expected, @"Objects are not in the correct order");
}

- (void)test_dependencyOrder_easyDependency
{
  DepObject *a = [DepObject depObjectWithIdentifier:@"A" children:@[ @"B" ]];
  DepObject *b = [DepObject depObjectWithIdentifier:@"B" children:@[ @"C" ]];
  DepObject *c = [DepObject depObjectWithIdentifier:@"C" children:@[]];

  NSDictionary<NSString *, DepObject *> *dict = @{@"A" : a, @"B" : b, @"C" : c};

  NSArray<NSString *> *orderedKeys = [dict orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DepObject *v) {
    return v.children;
  }];

  NSArray<NSString *> *expected = @[ @"C", @"B", @"A" ];
  XCTAssertEqualObjects(orderedKeys, expected, @"Objects are not in the correct order");
}

- (void)test_dependencyOrder_complexDep
{
  DepObject *mc1 = [DepObject depObjectWithIdentifier:@"MC1" children:@[ @"MC2", @"MC3", @"MC2", @"MC2", @"MC3" ]];
  DepObject *mc2 = [DepObject depObjectWithIdentifier:@"MC2" children:@[]];
  DepObject *mc3 = [DepObject depObjectWithIdentifier:@"MC3" children:@[ @"MC4" ]];
  DepObject *mc4 = [DepObject depObjectWithIdentifier:@"MC4" children:@[]];

  NSDictionary<NSString *, DepObject *> *dict = @{@"MC1" : mc1, @"MC2" : mc2, @"MC3" : mc3, @"MC4" : mc4};

  NSArray<NSString *> *orderedKeys = [dict orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DepObject *v) {
    return v.children;
  }];

  NSArray<NSString *> *expected = @[ @"MC2", @"MC4", @"MC3", @"MC1" ];
  XCTAssertEqualObjects(orderedKeys, expected, @"Objects are not in the correct order");
}

- (void)test_dependencyOrder_complexDep_withMutableCopy
{
  DepObject *mc4 = [DepObject depObjectWithIdentifier:@"origami.Velocity" children:@[]];
  DepObject *mc5 = [DepObject depObjectWithIdentifier:@"com.facebook.local.8009378707423339843" children:@[]];
  DepObject *mc6 = [DepObject depObjectWithIdentifier:@"com.facebook.local.11297571092256041249" children:@[]];

  DepObject *mc2 = [DepObject depObjectWithIdentifier:@"com.facebook.local.4168877372655118779"
                                             children:@[ @"origami.Velocity" ]];
  DepObject *mc3 = [DepObject depObjectWithIdentifier:@"com.facebook.local.105178422924422052"
                                             children:@[ @"origami.Velocity" ]];

  DepObject *mc1 = [DepObject depObjectWithIdentifier:@"com.facebook.local.10731340889810274882"
                                             children:@[
                                               @"com.facebook.local.4168877372655118779",
                                               @"com.facebook.local.105178422924422052",
                                               @"com.facebook.local.8009378707423339843",
                                               @"com.facebook.local.11297571092256041249"
                                             ]];

  NSDictionary<NSString *, DepObject *> *dict =
    [NSDictionary dictionaryWithObjects:@[ mc5, mc1, mc6, mc3, mc4, mc2 ]
                                forKeys:@[
                                  @"com.facebook.local.8009378707423339843",
                                  @"com.facebook.local.10731340889810274882",
                                  @"com.facebook.local.11297571092256041249",
                                  @"com.facebook.local.105178422924422052",
                                  @"origami.Velocity",
                                  @"com.facebook.local.4168877372655118779"
                                ]];

  // mutableCopy creates the same dictionary but calling allKeys returns
  // a different order that makes orderDictionaryKeysByDependencies fail
  dict = [dict mutableCopy];

  NSSet<NSString *> *expectedAllKeys = [NSSet setWithArray:@[
    @"com.facebook.local.11297571092256041249",
    @"com.facebook.local.10731340889810274882",
    @"origami.Velocity",
    @"com.facebook.local.105178422924422052",
    @"com.facebook.local.8009378707423339843",
    @"com.facebook.local.4168877372655118779"
  ]];
  XCTAssertEqualObjects(expectedAllKeys, [NSSet setWithArray:dict.allKeys]);

  NSArray<NSString *> *orderedKeys = [dict orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DepObject *v) {
    return v.children;
  }];

  NSMutableSet<NSString *> *seen = [NSMutableSet set];
  for (NSString *o in orderedKeys) {
    DepObject *t = dict[o];
    for (NSString *dep in t.children) {
      XCTAssertTrue([seen containsObject:dep]);
    }
    [seen addObject:t.identifier];
  }
}

- (void)test_dependencyOrder_cycleDependency
{
  DepObject *a = [DepObject depObjectWithIdentifier:@"A" children:@[ @"B" ]];
  DepObject *b = [DepObject depObjectWithIdentifier:@"B" children:@[ @"C" ]];
  DepObject *c = [DepObject depObjectWithIdentifier:@"C"
                                           children:@[ @"A" ]]; // Now C has a dependency on A, creating a cycle.

  NSDictionary<NSString *, DepObject *> *dict = @{@"A" : a, @"B" : b, @"C" : c};

  NSArray<NSString *> *orderedKeys = [dict orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DepObject *v) {
    return v.children;
  }];

  NSArray<NSString *> *expected = @[ @"C", @"B", @"A" ];
  XCTAssertEqualObjects(orderedKeys, expected, @"Objects are not in the correct order");
}

@end
