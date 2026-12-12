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

#import "DEComponentPopoverPortCategorySection.h"

#import <Model/DEPortModel.h>
#import <ViewUtils/DEComponentDetailAction.h>

#import "DEComponentPopoverPortSection.h"

@implementation DEComponentPopoverPortCategorySection {
  NSString *_title;
}

- (instancetype)initWithTitle:(NSString *)title
                      isInput:(BOOL)isInput
                        ports:(NSArray<DEPortModel *> *)ports
              defaultPortName:(NSString *)defaultPortName
            isDefaultCategory:(BOOL)isDefaultCategory
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _title = title;
  _isInput = isInput;
  _ports = ports;
  _defaultPortName = defaultPortName;
  _isDefaultCategory = isDefaultCategory;

  return self;
}

- (NSString *)sectionIdentifier
{
  return _title;
}

- (NSString *)sectionTitle
{
  return _title;
}

- (NSString *)defaultItemName
{
  return _defaultPortName;
}

- (NSUInteger)numberOfRowsInSection
{
  return _ports.count;
}

- (id)representedObjectForRowAtIndex:(NSUInteger)index
{
  return _ports[index];
}

+ (NSString *)addPortWithCategoryActionIdentifier
{
  return @"add-port-in-category";
}

+ (NSString *)deleteActionIdentifier
{
  return @"delete-port-in-category";
}

- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index
{
  return _ports[index].identifier;
}

- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index
{
  NSString *title = _ports[index].name;
  if (title.length) {
    return title;
  }

  return [NSString stringWithFormat:@"%@ #%lu", _defaultPortName, (unsigned long)(index + 1)];
}

- (DEComponentDetailAction *)actionForSection
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.addPortWithCategoryActionIdentifier
                                                  icon:[NSImage imageNamed:@"plus_circle"]
                                       showOnlyOnHover:YES];
}

- (DEComponentDetailAction *)actionForRowAtIndex:(NSUInteger)index
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.deleteActionIdentifier
                                                  icon:[NSImage imageNamed:@"trash"]
                                       showOnlyOnHover:YES];
}

- (DEComponentDetailAction *)altActionForRowAtIndex:(NSUInteger)index
{
  return [DEComponentDetailAction actionWithIdentifier:DEComponentPopoverPortSection.showDuplicateDeleteMenuIdentifier
                                                  icon:nil
                                       showOnlyOnHover:YES];
}

@end
