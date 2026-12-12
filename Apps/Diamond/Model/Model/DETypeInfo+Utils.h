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

#import <Foundation/Foundation.h>

#import <Model/DETypeInfo.h>

@class DEValue;

@interface DETypeInfo (Utils)

- (DEFloat)constrainFloatValue:(DEFloat)value;
- (DEFloat)constrainFloatValue:(DEFloat)value component:(NSUInteger)component;
- (DEInteger)constrainIntegerValue:(DEInteger)value;
- (DEInteger)constrainIntegerValue:(DEInteger)value component:(NSUInteger)component;

/**
 This is a generic version that will call one of the methods above based on the type info.
 If the value has multiple components then it will constrain all of them based on the min/max of each component

 @param value The value to constrain
 @return A value which may be constrained or == to the input value if no constraining is needed
 */
- (DEValue *)valueAfterConstrainingToMinMax:(DEValue *)value;

@end
