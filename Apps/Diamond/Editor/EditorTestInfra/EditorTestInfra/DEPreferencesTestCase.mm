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

#import "DEPreferencesTestCase.h"

#import <OCMock/OCMock.h>

#import <DiamondPreferences/DEPreferences.h>

@implementation DEPreferencesTestCase {
  NSDictionary<NSString *, NSNumber *> *_preferencesOverride;
  NSString *_preferencesGroup;
}

- (instancetype)initWithInvocation:(NSInvocation *)invocation
                  preferencesGroup:(nullable NSString *)preferencesGroup
               preferencesOverride:(nullable NSDictionary<NSString *, NSNumber *> *)preferencesOverride
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.invocation = invocation;
  _preferencesOverride = [preferencesOverride copy];
  _preferencesGroup = [preferencesGroup copy];
  return self;
}

- (void)setUp
{
  [self loadPreferences];
}

- (void)loadPreferences
{
  if (_preferencesOverride == nil || _preferencesOverride.count == 0) {
    return;
  }
  NSLog(@"***** RUNNING PREFERENCE GROUP [%@] ******", _preferencesGroup);

  id preferences = OCMClassMock([DEPreferences class]);

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
  [_preferencesOverride
    enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, NSNumber *_Nonnull obj, BOOL *_Nonnull stop) {
      SEL selector = NSSelectorFromString(key);
      if ([[DEPreferences class] respondsToSelector:selector]) {
        OCMStub([preferences performSelector:selector]).andReturn(obj.integerValue);
        NSLog(@"%@ -> %@", key, obj);
      }
    }];
#pragma clang diagnostic pop
}

+ (NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *)preferences
{
  // this method needs to be overwritten.
  return @{};
}

+ (XCTestSuite *)defaultTestSuite
{
  XCTestSuite *suite = [[XCTestSuite alloc] initWithName:NSStringFromClass(self)];
  for (NSInvocation *invocation in self.testInvocations) {
    if ([self preferences].count == 0) {
      [suite addTest:[[self.class alloc] initWithInvocation:invocation preferencesGroup:nil preferencesOverride:nil]];
    } else {
      [[self preferences] enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key,
                                                              NSDictionary<NSString *, NSNumber *> *_Nonnull obj,
                                                              BOOL *_Nonnull stop) {
        SEL selector = invocation.selector;
        NSMethodSignature *signature = [self.class instanceMethodSignatureForSelector:selector];
        NSInvocation *newInvoke = [NSInvocation invocationWithMethodSignature:signature];
        newInvoke.selector = selector;
        [suite addTest:[[self.class alloc] initWithInvocation:newInvoke preferencesGroup:key preferencesOverride:obj]];
      }];
    }
  }
  return suite;
}

@end
