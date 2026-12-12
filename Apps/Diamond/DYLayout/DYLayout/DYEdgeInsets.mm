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

#import "DYEdgeInsets.h"

#import "DYUtils.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYEdgeInsets

+ (instancetype)Zero
{
  static DYEdgeInsets *insets = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    insets = [DYEdgeInsets T:0 R:0 B:0 L:0];
  });
  return insets;
}

- (instancetype)initWithT:(DYFloat)t R:(DYFloat)r B:(DYFloat)b L:(DYFloat)l
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _top = t;
  _left = l;
  _bottom = b;
  _right = r;

  return self;
}

+ (instancetype)T:(DYFloat)t R:(DYFloat)r B:(DYFloat)b L:(DYFloat)l
{
  return [[self.class alloc] initWithT:t R:r B:b L:l];
}

+ (instancetype)Same:(DYFloat)same
{
  return [self T:same R:same B:same L:same];
}

+ (instancetype)Top:(DYFloat)t
{
  return [self T:t R:0 B:0 L:0];
}

+ (instancetype)Right:(DYFloat)r
{
  return [self T:0 R:r B:0 L:0];
}

+ (instancetype)Bottom:(DYFloat)b
{
  return [self T:0 R:0 B:b L:0];
}

+ (instancetype)Left:(DYFloat)l
{
  return [self T:0 R:0 B:0 L:l];
}

+ (instancetype)Horizontal:(DYFloat)h
{
  return [self T:0 R:h B:0 L:h];
}

+ (instancetype)Vertical:(DYFloat)v
{
  return [self T:v R:0 B:v L:0];
}

+ (instancetype)H:(DYFloat)h V:(DYFloat)v
{
  return [self T:v R:h B:v L:h];
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToEdgeInset:object];
}

- (BOOL)isEqualToEdgeInset:(DYEdgeInsets *)other
{
  if (other == self) {
    return YES;
  }

  return other && (DYFloatEquals(_top, other->_top)) && (DYFloatEquals(_left, other->_left)) &&
    (DYFloatEquals(_bottom, other->_bottom)) && (DYFloatEquals(_right, other->_right));
}

@end

NS_ASSUME_NONNULL_END
