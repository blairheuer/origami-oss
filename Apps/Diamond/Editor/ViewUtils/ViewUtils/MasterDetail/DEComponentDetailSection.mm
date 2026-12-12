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

#import "DEComponentDetailSection.h"

#import <Utils/DESafeAccess.h>

@implementation DEComponentDetailSection

- (NSString *)deleteActionIdentifier
{
  NSAssert(0, @"should be overridden");
  return @"";
}

- (NSString *)sectionTitle
{
  return @"";
}

- (NSString *)sectionIdentifier
{
  NSAssert(0, @"should be overridden");
  return @"";
}

- (NSString *)defaultItemName
{
  NSAssert(0, @"should be overridden");
  return @"";
}

- (BOOL)isEqual:(id)object
{
  if (auto section = DESafeCastToClass(object, DEComponentDetailSection)) {
    return [section.sectionIdentifier isEqualToString:self.sectionIdentifier];
  }
  return false;
}

- (nullable DEComponentDetailAction *)actionForSection
{
  return nil;
}

- (NSUInteger)numberOfRowsInSection
{
  return 0;
}

- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index
{
  return @"";
}

- (nullable id)representedObjectForRowAtIndex:(NSUInteger)index
{
  return nil;
}

- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index
{
  NSAssert(0, @"should be overridden");
  return 0;
}

- (nullable DEComponentDetailAction *)actionForRowAtIndex:(NSUInteger)index
{
  return nil;
}

- (nullable DEComponentDetailAction *)altActionForRowAtIndex:(NSUInteger)index
{
  return nil;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

@end
