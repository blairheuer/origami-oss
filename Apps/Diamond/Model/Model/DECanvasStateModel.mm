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

#import "DECanvasStateModel.h"

#import <objc/runtime.h>

#import <DEDevice/DEDeviceInfo.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEPatchModel.h"

@implementation DECanvasStateModel {
  DECanvasStateType _stateType;
  DEIdentifier _patchID;
}

+ (instancetype)modelWithName:(NSString *)name
                      stateID:(DEIdentifier)stateID
                    stateType:(DECanvasStateType)stateType
                      patchID:(DEIdentifier)patchID
         renderRootIdentifier:(DEIdentifier)renderRootIdentifier
                resizableSize:(CGSize)resizableSize
             absolutePosition:(CGPoint)absolutePosition
{
  DECanvasStateModel *m = [[self alloc] init];
  if (!m) {
    return nil;
  }

  m->_name = [name copy];
  m->_stateID = stateID;
  m->_stateType = stateType;
  m->_patchID = patchID;
  m->_renderRootIdentifier = renderRootIdentifier;
  m->_resizableSize = resizableSize;
  m->_absolutePosition = absolutePosition;

  return m;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToCanvasStateModel:object];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqualToCanvasStateModel:(DECanvasStateModel *)object
{
  return _stateID == object->_stateID && _stateType == object->_stateType && _patchID == object->_patchID &&
    _renderRootIdentifier == object->_renderRootIdentifier &&
    (_name == object->_name || [_name isEqualToString:object->_name]) &&
    (CGSizeEqualToSize(_resizableSize, object->_resizableSize)) &&
    (CGPointEqualToPoint(_absolutePosition, object->_absolutePosition));
}

- (NSString *)description
{
#if TARGET_OS_OSX
  return [NSString stringWithFormat:@"<%@: %p name:%@ stateID:%llu renderRoot:%llu position:%@ resizable:%@>",
                                    self.class,
                                    self,
                                    _name,
                                    _stateID,
                                    _renderRootIdentifier,
                                    NSStringFromPoint(_absolutePosition),
                                    NSStringFromSize(_resizableSize)];
#elif TARGET_OS_IOS
  return [NSString stringWithFormat:@"<%@: %p name:%@ stateID:%llu renderRoot:%llu position:%@ resizable:%@>",
                                    self.class,
                                    self,
                                    _name,
                                    _stateID,
                                    _renderRootIdentifier,
                                    NSStringFromCGPoint(_absolutePosition),
                                    NSStringFromCGSize(_resizableSize)];
#endif
}

- (BOOL)isScreen
{
  return _stateType == DECanvasStateTypeScreen;
}

- (BOOL)isComponent
{
  return _stateType == DECanvasStateTypeComponent;
}

- (DEIdentifier)evaluatorID
{
  if (self.isComponent) {
    // Components use their cause patch as their Evaluator identifier.
    return _patchID;
  } else {
    // Non-component states all render with the shared canvas evaluator.
    return DECanvasEvaluator;
  }
}

- (BOOL)hasSizeOverride
{
  return !CGSizeEqualToSize(_resizableSize, CGSizeZero);
}

- (CGSize)canvasArtboardSizeWithDevice:(DEDeviceInfo *)device
{
  return self.hasSizeOverride ? _resizableSize : device.screenSize;
}

@end
