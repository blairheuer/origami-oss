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

#import "DEPreference.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPreference

- (instancetype)initWithName:(NSString *)name
                        desc:(NSString *)desc
                         key:(NSString *)key
                        kind:(DEPreferenceKind)kind
                      getter:(SEL)getter
                      setter:(SEL)setter
                    resetter:(SEL)resetter
                        type:(DEPreferenceType)type
             restartRequired:(BOOL)restartRequired
                      engine:(BOOL)engine
                     options:(nullable NSArray<DEPreferenceOption *> *)options
              windowCategory:(nullable NSString *)windowCategory
               windowSection:(nullable NSString *)windowSection
             windowDebugOnly:(BOOL)windowDebugOnly
          windowInternalOnly:(BOOL)windowInternalOnly
                 snapshotKey:(nullable NSString *)snapshotKey
                defaultValue:(nullable id)defaultValue
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(desc, @"Expected `desc` to be non-nil");
  DEReportMustFixIfNil(key, @"Expected `key` to be non-nil");

  self = [super init];
  if (self) {
    _name = [name copy];
    _desc = [desc copy];
    _key = [key copy];
    _kind = kind;
    _getter = getter;
    _setter = setter;
    _resetter = resetter;
    _type = type;
    _restartRequired = restartRequired;
    _engine = engine;
    _options = [options copy];
    _windowCategory = [windowCategory copy];
    _windowSection = [windowSection copy];
    _windowDebugOnly = windowDebugOnly;
    _windowInternalOnly = windowInternalOnly;
    _snapshotKey = [snapshotKey copy];
    _defaultValue = [defaultValue copy];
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
  if (![object isKindOfClass:[DEPreference class]]) {
    return NO;
  }
  DEPreference *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_desc, other->_desc) &&
    DEModelObjectsEqual(_key, other->_key) && _kind == other->_kind && _getter == other->_getter &&
    _setter == other->_setter && _resetter == other->_resetter && _type == other->_type &&
    _restartRequired == other->_restartRequired && _engine == other->_engine &&
    DEModelObjectsEqual(_options, other->_options) && DEModelObjectsEqual(_windowCategory, other->_windowCategory) &&
    DEModelObjectsEqual(_windowSection, other->_windowSection) && _windowDebugOnly == other->_windowDebugOnly &&
    _windowInternalOnly == other->_windowInternalOnly && DEModelObjectsEqual(_snapshotKey, other->_snapshotKey) &&
    DEModelObjectsEqual(_defaultValue, other->_defaultValue);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, _desc.hash);
  hash = DEModelHashCombine(hash, _key.hash);
  hash = DEModelHashCombine(hash, (NSUInteger)_kind);
  hash = DEModelHashCombine(hash, DEModelHashSelector(_getter));
  hash = DEModelHashCombine(hash, DEModelHashSelector(_setter));
  hash = DEModelHashCombine(hash, DEModelHashSelector(_resetter));
  hash = DEModelHashCombine(hash, (NSUInteger)_type);
  hash = DEModelHashCombine(hash, (NSUInteger)_restartRequired);
  hash = DEModelHashCombine(hash, (NSUInteger)_engine);
  hash = DEModelHashCombine(hash, _options.hash);
  hash = DEModelHashCombine(hash, _windowCategory.hash);
  hash = DEModelHashCombine(hash, _windowSection.hash);
  hash = DEModelHashCombine(hash, (NSUInteger)_windowDebugOnly);
  hash = DEModelHashCombine(hash, (NSUInteger)_windowInternalOnly);
  hash = DEModelHashCombine(hash, _snapshotKey.hash);
  return DEModelHashCombine(hash, [_defaultValue hash]);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t name: %@; \n\t desc: %@; \n\t key: %@; \n\t kind: %tu; \n\t getter: %@; \n\t setter: %@; \n\t resetter: %@; \n\t type: %tu; \n\t restartRequired: %d; \n\t engine: %d; \n\t options: %@; \n\t windowCategory: %@; \n\t windowSection: %@; \n\t windowDebugOnly: %d; \n\t windowInternalOnly: %d; \n\t snapshotKey: %@; \n\t defaultValue: %@; \n",
      [super description],
      _name,
      _desc,
      _key,
      _kind,
      NSStringFromSelector(_getter),
      NSStringFromSelector(_setter),
      NSStringFromSelector(_resetter),
      _type,
      _restartRequired,
      _engine,
      _options,
      _windowCategory,
      _windowSection,
      _windowDebugOnly,
      _windowInternalOnly,
      _snapshotKey,
      _defaultValue];
}

@end

NS_ASSUME_NONNULL_END
