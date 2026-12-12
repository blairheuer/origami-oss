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

#import "DESKSLStaticShaderPorts.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESKSLStaticShaderPorts

- (instancetype)initWithSkslPort:(DEPortModel *)skslPort metalPort:(nullable DEPortModel *)metalPort
{
  DEReportMustFixIfNil(skslPort, @"Expected `skslPort` to be non-nil");
  self = [super init];
  if (self) {
    _skslPort = [skslPort copy];
    _metalPort = [metalPort copy];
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
  if (![object isKindOfClass:[DESKSLStaticShaderPorts class]]) {
    return NO;
  }
  DESKSLStaticShaderPorts *other = object;
  return DEModelObjectsEqual(_skslPort, other->_skslPort) && DEModelObjectsEqual(_metalPort, other->_metalPort);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _skslPort.hash);
  return DEModelHashCombine(hash, _metalPort.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t skslPort: %@; \n\t metalPort: %@; \n", [super description], _skslPort, _metalPort];
}

@end

NS_ASSUME_NONNULL_END
