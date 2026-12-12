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

#import <string.h>

#import <ModelSupport/DEModelHash.h>

BOOL DEModelObjectsEqual(id left, id right)
{
  return left == right || [left isEqual:right];
}

NSUInteger DEModelHashCombine(NSUInteger seed, NSUInteger value)
{
#if __LP64__
  const NSUInteger constant = 0x9e3779b97f4a7c15ULL;
#else
  const NSUInteger constant = 0x9e3779b9UL;
#endif
  return seed ^ (value + constant + (seed << 6) + (seed >> 2));
}

NSUInteger DEModelHashUInt64(uint64_t value)
{
#if __LP64__
  return (NSUInteger)value;
#else
  return (NSUInteger)(value ^ (value >> 32));
#endif
}

NSUInteger DEModelHashFloat(float value)
{
  if (value == 0.0f) {
    return 0;
  }

  uint32_t bits = 0;
  memcpy(&bits, &value, sizeof(bits));
  return (NSUInteger)bits;
}

NSUInteger DEModelHashDouble(double value)
{
  if (value == 0.0) {
    return 0;
  }

  uint64_t bits = 0;
  memcpy(&bits, &value, sizeof(bits));
  return DEModelHashUInt64(bits);
}

NSUInteger DEModelHashCGFloat(CGFloat value)
{
#if CGFLOAT_IS_DOUBLE
  return DEModelHashDouble(value);
#else
  return DEModelHashFloat(value);
#endif
}

NSUInteger DEModelHashRange(NSRange value)
{
  NSUInteger hash = DEModelHashCombine(0, value.location);
  return DEModelHashCombine(hash, value.length);
}

NSUInteger DEModelHashPoint(CGPoint value)
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashCGFloat(value.x));
  return DEModelHashCombine(hash, DEModelHashCGFloat(value.y));
}

NSUInteger DEModelHashSize(CGSize value)
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashCGFloat(value.width));
  return DEModelHashCombine(hash, DEModelHashCGFloat(value.height));
}

NSUInteger DEModelHashRect(CGRect value)
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashPoint(value.origin));
  return DEModelHashCombine(hash, DEModelHashSize(value.size));
}

NSUInteger DEModelHashSelector(SEL value)
{
  return value ? NSStringFromSelector(value).hash : 0;
}
