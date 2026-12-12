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

#import "DESystemMakerComponentModel.h"

#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>

@implementation DESystemMakerComponentModel

+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                               name:(NSString *)name
                        documentURL:(NSURL *)URL
                   shouldBeExported:(BOOL)exported
{
  DESystemMakerComponentModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_identifier = identifier;
  model->_shouldBeExported = exported;
  model->_documentURL = [URL copy];
  model->_name = [name copy];

  return model;
}

+ (instancetype)modelWithRepresentation:(NSDictionary *)representation
{
  DESystemMakerComponentModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_identifier = [representation[@"identifier"] deIdentifierValue];
  model->_shouldBeExported = [representation[@"export"] boolValue];
  NSString *const documentURLString = DESafeString(representation[@"documentURL"]);
  model->_documentURL = documentURLString ? [NSURL URLWithString:documentURLString] : nil;
  model->_name = [representation[@"name"] copy];

  return model;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DESystemMakerComponentModel class]] && [self isEqualToComponentModel:object];
}

- (BOOL)isEqualToComponentModel:(DESystemMakerComponentModel *)object
{
  return object.identifier == self.identifier && object.shouldBeExported == self.shouldBeExported &&
    (object.documentURL == self.documentURL || [object.documentURL isEqual:self.documentURL]) &&
    (object.name == self.name || [object.name isEqualToString:self.name]);
}

- (NSDictionary *)dictionaryRepresentation
{
  return @{
    @"identifier" : @(self.identifier),
    @"export" : @(self.shouldBeExported),
    @"documentURL" : [_documentURL absoluteString],
    @"name" : _name
  };
}

@end
