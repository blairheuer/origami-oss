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

#import "DEPortModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortEditorData.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortModel

- (instancetype)initWithName:(nullable NSString *)name
                  identifier:(DEIdentifier)identifier
                         tag:(DEIdentifier)tag
                    typeInfo:(DETypeInfo *)typeInfo
                defaultValue:(DEValue *)defaultValue
                  editorData:(DEPortEditorData *)editorData
                loopBehavior:(DEPortLoopBehavior)loopBehavior
               virtualPortID:(DEIdentifier)virtualPortID
{
  DEReportMustFixIfNil(typeInfo, @"Expected `typeInfo` to be non-nil");
  DEReportMustFixIfNil(defaultValue, @"Expected `defaultValue` to be non-nil");
  DEReportMustFixIfNil(editorData, @"Expected `editorData` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _identifier = identifier;
    _tag = tag;
    _typeInfo = [typeInfo copy];
    _defaultValue = [defaultValue copy];
    _editorData = [editorData copy];
    _loopBehavior = loopBehavior;
    _virtualPortID = virtualPortID;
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
  if (![object isKindOfClass:[DEPortModel class]]) {
    return NO;
  }
  DEPortModel *other = object;
  return DEModelObjectsEqual(_name, other->_name) && _identifier == other->_identifier && _tag == other->_tag &&
    DEModelObjectsEqual(_typeInfo, other->_typeInfo) && DEModelObjectsEqual(_defaultValue, other->_defaultValue) &&
    DEModelObjectsEqual(_editorData, other->_editorData) && _loopBehavior == other->_loopBehavior &&
    _virtualPortID == other->_virtualPortID;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_identifier));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_tag));
  hash = DEModelHashCombine(hash, _typeInfo.hash);
  hash = DEModelHashCombine(hash, _defaultValue.hash);
  hash = DEModelHashCombine(hash, _editorData.hash);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_loopBehavior));
  return DEModelHashCombine(hash, DEModelHashUInt64(_virtualPortID));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t name: %@; \n\t identifier: %llu; \n\t tag: %llu; \n\t typeInfo: %@; \n\t defaultValue: %@; \n\t editorData: %@; \n\t loopBehavior: %tu; \n\t virtualPortID: %llu; \n",
      [super description],
      _name,
      static_cast<unsigned long long>(_identifier),
      static_cast<unsigned long long>(_tag),
      _typeInfo,
      _defaultValue,
      _editorData,
      static_cast<NSUInteger>(_loopBehavior),
      static_cast<unsigned long long>(_virtualPortID)];
}

@end

NS_ASSUME_NONNULL_END
