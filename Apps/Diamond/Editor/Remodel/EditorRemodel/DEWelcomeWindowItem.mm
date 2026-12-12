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

#import "DEWelcomeWindowItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEWelcomeWindowItemSubtype) {
  DEWelcomeWindowItemSubtypeTemplate,
  DEWelcomeWindowItemSubtypeComponent,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEWelcomeWindowItem ()
- (instancetype)initWithSubtype:(DEWelcomeWindowItemSubtype)subtype;
@end

@implementation DEWelcomeWindowItem {
  DEWelcomeWindowItemSubtype _subtype;
  DEWelcomeWindowTemplateModel *_template_model;
  DEWelcomeWindowComponentModel *_component_model;
}

+ (instancetype)componentWithModel:(DEWelcomeWindowComponentModel *)model
{
  DEReportMustFixIfNil(model, @"Expected `model` to be non-nil");
  DEWelcomeWindowItem *object = [[self alloc] initWithSubtype:DEWelcomeWindowItemSubtypeComponent];
  object->_component_model = model;
  return object;
}

+ (instancetype)templateWithModel:(DEWelcomeWindowTemplateModel *)model
{
  DEReportMustFixIfNil(model, @"Expected `model` to be non-nil");
  DEWelcomeWindowItem *object = [[self alloc] initWithSubtype:DEWelcomeWindowItemSubtypeTemplate];
  object->_template_model = model;
  return object;
}

- (instancetype)initWithSubtype:(DEWelcomeWindowItemSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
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
  if (![object isKindOfClass:[DEWelcomeWindowItem class]]) {
    return NO;
  }
  DEWelcomeWindowItem *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEWelcomeWindowItemSubtypeTemplate:
      return DEModelObjectsEqual(_template_model, other->_template_model);
    case DEWelcomeWindowItemSubtypeComponent:
      return DEModelObjectsEqual(_component_model, other->_component_model);
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEWelcomeWindowItemSubtypeTemplate:
      return DEModelHashCombine(hash, _template_model.hash);
    case DEWelcomeWindowItemSubtypeComponent:
      return DEModelHashCombine(hash, _component_model.hash);
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEWelcomeWindowItemSubtypeTemplate:
      return [NSString stringWithFormat:@"%@ - template \n\t model: %@; \n", [super description], _template_model];
    case DEWelcomeWindowItemSubtypeComponent:
      return [NSString stringWithFormat:@"%@ - component \n\t model: %@; \n", [super description], _component_model];
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchTemplate:(nullable NS_NOESCAPE DEWelcomeWindowItemTemplateMatchHandler)templateMatchHandler
            component:(nullable NS_NOESCAPE DEWelcomeWindowItemComponentMatchHandler)componentMatchHandler
{
  switch (_subtype) {
    case DEWelcomeWindowItemSubtypeTemplate:
      if (templateMatchHandler) {
        templateMatchHandler(_template_model);
      }
      return;
    case DEWelcomeWindowItemSubtypeComponent:
      if (componentMatchHandler) {
        componentMatchHandler(_component_model);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEWelcomeWindowItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
