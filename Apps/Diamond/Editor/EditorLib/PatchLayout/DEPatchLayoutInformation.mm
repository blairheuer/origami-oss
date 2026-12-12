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

#import "DEPatchLayoutInformation.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchLayoutInformation

- (instancetype)initWithPosition:(CGPoint)position
                            size:(CGSize)size
                          inputs:(NSArray<DEPortModel *> *)inputs
                         outputs:(NSArray<DEPortModel *> *)outputs
{
  DEReportMustFixIfNil(inputs, @"Expected `inputs` to be non-nil");
  DEReportMustFixIfNil(outputs, @"Expected `outputs` to be non-nil");
  self = [super init];
  if (self) {
    _position = position;
    _size = size;
    _inputs = [inputs copy];
    _outputs = [outputs copy];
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
  if (![object isKindOfClass:[DEPatchLayoutInformation class]]) {
    return NO;
  }
  DEPatchLayoutInformation *other = object;
  return CGPointEqualToPoint(_position, other->_position) && CGSizeEqualToSize(_size, other->_size) &&
    DEModelObjectsEqual(_inputs, other->_inputs) && DEModelObjectsEqual(_outputs, other->_outputs);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashPoint(_position));
  hash = DEModelHashCombine(hash, DEModelHashSize(_size));
  hash = DEModelHashCombine(hash, _inputs.hash);
  return DEModelHashCombine(hash, _outputs.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t position: %@; \n\t size: %@; \n\t inputs: %@; \n\t outputs: %@; \n",
                                    [super description],
                                    NSStringFromPoint(_position),
                                    NSStringFromSize(_size),
                                    _inputs,
                                    _outputs];
}

@end

NS_ASSUME_NONNULL_END
