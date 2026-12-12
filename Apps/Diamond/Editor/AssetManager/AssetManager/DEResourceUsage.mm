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

#import "DEResourceUsage.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEResourceUsage

- (instancetype)initWithOpaque:(DEIdentifier)opaque
                          type:(DEResourceUsageType)type
                         ports:(NSArray<NSNumber *> *)ports
                    containers:(NSArray<DEPatchContainer *> *)containers
                    components:(NSArray<DEComponent *> *)components
{
  DEReportMustFixIfNil(ports, @"Expected `ports` to be non-nil");
  DEReportMustFixIfNil(containers, @"Expected `containers` to be non-nil");
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  self = [super init];
  if (self) {
    _opaque = opaque;
    _type = type;
    _ports = [ports copy];
    _containers = [containers copy];
    _components = [components copy];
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
  if (![object isKindOfClass:[DEResourceUsage class]]) {
    return NO;
  }
  DEResourceUsage *other = object;
  return _opaque == other->_opaque && _type == other->_type && DEModelObjectsEqual(_ports, other->_ports) &&
    DEModelObjectsEqual(_containers, other->_containers) && DEModelObjectsEqual(_components, other->_components);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_opaque));
  hash = DEModelHashCombine(hash, _type);
  hash = DEModelHashCombine(hash, _ports.hash);
  hash = DEModelHashCombine(hash, _containers.hash);
  return DEModelHashCombine(hash, _components.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:
                @"%@ - \n\t opaque: %llu; \n\t type: %lu; \n\t ports: %@; \n\t containers: %@; \n\t components: %@; \n",
                [super description],
                static_cast<unsigned long long>(_opaque),
                static_cast<unsigned long>(_type),
                _ports,
                _containers,
                _components];
}

@end

NS_ASSUME_NONNULL_END
