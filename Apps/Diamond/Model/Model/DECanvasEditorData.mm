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

#import "DECanvasEditorData.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECanvasEditorData

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                          position:(CGPoint)position
                     resizableSize:(CGSize)resizableSize
{
  self = [super init];
  if (self) {
    _identifier = identifier;
    _position = position;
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
  if (![object isKindOfClass:[DECanvasEditorData class]]) {
    return NO;
  }
  DECanvasEditorData *other = object;
  return _identifier == other->_identifier && CGPointEqualToPoint(_position, other->_position) &&
    CGSizeEqualToSize(_resizableSize, other->_resizableSize);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_identifier));
  hash = DEModelHashCombine(hash, DEModelHashPoint(_position));
  return DEModelHashCombine(hash, DEModelHashSize(_resizableSize));
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t identifier: %llu; \n\t position: {%g, %g}; \n\t resizableSize: {%g, %g}; \n",
                               [super description],
                               static_cast<unsigned long long>(_identifier),
                               static_cast<double>(_position.x),
                               static_cast<double>(_position.y),
                               static_cast<double>(_resizableSize.width),
                               static_cast<double>(_resizableSize.height)];
}

@end

NS_ASSUME_NONNULL_END
