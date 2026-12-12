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

#import "DEComponentPopoverDetailsSection.h"

#import <ViewUtils/DEComponentDetailAction.h>

@implementation DEComponentPopoverDetailsSection

+ (NSString *)sectionIdentifier
{
  return @"name-and-details-section";
}

- (NSString *)sectionTitle
{
  return @"Component";
}

- (NSString *)sectionIdentifier
{
  return self.class.sectionIdentifier;
}

- (NSString *)defaultItemName
{
  return @"";
}

- (NSUInteger)numberOfRowsInSection
{
  return 1;
}

- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index
{
  return @"Name & Details";
}

- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index
{
  return kComponentDetailSectionRowItemIdentifier;
}

@end
