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

#import "DETextStyleCategory.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETextStyleModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETextStyleCategory

- (instancetype)initWithName:(NSString *)name textStyles:(NSArray<DETextStyleModel *> *)textStyles
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(textStyles, @"Expected `textStyles` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _textStyles = [textStyles copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DETextStyleCategory class]]) {
    return NO;
  }
  DETextStyleCategory *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_textStyles, other->_textStyles);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  return DEModelHashCombine(hash, _textStyles.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t name: %@; \n\t textStyles: %@; \n", [super description], _name, _textStyles];
}

@end

NS_ASSUME_NONNULL_END
