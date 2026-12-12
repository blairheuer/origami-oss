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

#import "DERendererInspector.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DERendererInspector

- (instancetype)initWithInspector:(DRRenderStateInspector *)inspector
           rootRendererIdentifier:(DEIdentifier)rootRendererIdentifier
                    resizableSize:(CGSize)resizableSize
{
  DEReportMustFixIfNil(inspector, @"Expected `inspector` to be non-nil");
  self = [super init];
  if (self) {
    _inspector = [inspector copy];
    _rootRendererIdentifier = rootRendererIdentifier;
    _resizableSize = resizableSize;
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
  if (![object isKindOfClass:[DERendererInspector class]]) {
    return NO;
  }
  DERendererInspector *other = object;
  return DEModelObjectsEqual(_inspector, other->_inspector) &&
    _rootRendererIdentifier == other->_rootRendererIdentifier &&
    CGSizeEqualToSize(_resizableSize, other->_resizableSize);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _inspector.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_rootRendererIdentifier));
  return DEModelHashCombine(hash, DEModelHashSize(_resizableSize));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t inspector: %@; \n\t rootRendererIdentifier: %llu; \n\t resizableSize: %@; \n",
                     [super description],
                     _inspector,
                     static_cast<unsigned long long>(_rootRendererIdentifier),
                     NSStringFromSize(_resizableSize)];
}

@end

NS_ASSUME_NONNULL_END
