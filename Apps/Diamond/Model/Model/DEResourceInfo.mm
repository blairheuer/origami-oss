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

#import "DEResourceInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEResourceInfo

- (instancetype)initWithOpaque:(DEIdentifier)opaque
                          type:(DEResourceType)type
                 containerType:(DEIdentifier)containerType
                          size:(CGSize)size
                         scale:(CGFloat)scale
                      duration:(CGFloat)duration
                          name:(nullable NSString *)name
                           key:(nullable NSString *)key
                  documentType:(nullable NSString *)documentType
                   urlsForType:(NSDictionary<NSNumber *, NSURL *> *)urlsForType
                      fileSize:(nullable NSNumber *)fileSize
                    fileUTType:(nullable NSString *)fileUTType
{
  DEReportMustFixIfNil(urlsForType, @"Expected `urlsForType` to be non-nil");
  self = [super init];
  if (self) {
    _opaque = opaque;
    _type = type;
    _containerType = containerType;
    _size = size;
    _scale = scale;
    _duration = duration;
    _name = [name copy];
    _key = [key copy];
    _documentType = [documentType copy];
    _urlsForType = [urlsForType copy];
    _fileSize = [fileSize copy];
    _fileUTType = [fileUTType copy];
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
  if (![object isKindOfClass:[DEResourceInfo class]]) {
    return NO;
  }
  DEResourceInfo *other = object;
  return _opaque == other->_opaque && _type == other->_type && _containerType == other->_containerType &&
    CGSizeEqualToSize(_size, other->_size) && _scale == other->_scale && _duration == other->_duration &&
    DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_key, other->_key) &&
    DEModelObjectsEqual(_documentType, other->_documentType) &&
    DEModelObjectsEqual(_urlsForType, other->_urlsForType) && DEModelObjectsEqual(_fileSize, other->_fileSize) &&
    DEModelObjectsEqual(_fileUTType, other->_fileUTType);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_opaque));
  hash = DEModelHashCombine(hash, _type);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_containerType));
  hash = DEModelHashCombine(hash, DEModelHashSize(_size));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_scale));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_duration));
  hash = DEModelHashCombine(hash, _name.hash);
  hash = DEModelHashCombine(hash, _key.hash);
  hash = DEModelHashCombine(hash, _documentType.hash);
  hash = DEModelHashCombine(hash, _urlsForType.hash);
  hash = DEModelHashCombine(hash, _fileSize.hash);
  return DEModelHashCombine(hash, _fileUTType.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t opaque: %llu; \n\t type: %tu; \n\t containerType: %llu; \n\t size: {%f, %f}; \n\t scale: %f; \n\t duration: %f; \n\t name: %@; \n\t key: %@; \n\t documentType: %@; \n\t urlsForType: %@; \n\t fileSize: %@; \n\t fileUTType: %@; \n",
      [super description],
      _opaque,
      _type,
      _containerType,
      _size.width,
      _size.height,
      _scale,
      _duration,
      _name,
      _key,
      _documentType,
      _urlsForType,
      _fileSize,
      _fileUTType];
}

@end

NS_ASSUME_NONNULL_END
