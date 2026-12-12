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

#import "DECanvasGestureState.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECanvasGestureState

- (instancetype)initWithRecognizerState:(NSGestureRecognizerState)recognizerState
                            translation:(CGPoint)translation
                               rotation:(CGFloat)rotation
{
  if ((self = [super init])) {
    _recognizerState = recognizerState;
    _translation = translation;
    _rotation = rotation;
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
  if (![object isKindOfClass:[DECanvasGestureState class]]) {
    return NO;
  }
  DECanvasGestureState *other = object;
  return _recognizerState == other->_recognizerState && CGPointEqualToPoint(_translation, other->_translation) &&
    _rotation == other->_rotation;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _recognizerState);
  hash = DEModelHashCombine(hash, DEModelHashPoint(_translation));
  return DEModelHashCombine(hash, DEModelHashCGFloat(_rotation));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t recognizerState: %@; \n\t translation: %@; \n\t rotation: %@; \n",
                                    [super description],
                                    @(_recognizerState),
                                    NSStringFromPoint(_translation),
                                    @(_rotation)];
}

@end

NS_ASSUME_NONNULL_END
