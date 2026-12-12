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

#import <Model/DEValue.h>

@class DETypeInfo;

NS_ASSUME_NONNULL_BEGIN

// Category that provides some utilities to work with values that have dependencies.
//
// When type info contains a dependency vector for example on corner radius
// where the value of top-right and bottom left are dependent on top-left.
// Meaning: Unless any of those values are modified, they use the same value as top-left.

@interface DEValue (Dependency)

// Returns true if a component has a dependency based on typeInfo dependencyVector
- (BOOL)isComponentDependent:(NSUInteger)component onType:(DETypeInfo *)typeInfo;

// For a single component if it has a dependency it returns the value that should be displayed.
- (DEValue *)resolveDependencyForComponent:(NSUInteger)component onType:(DETypeInfo *)typeInfo;

// Returns a value with all values unwrapped from the dependency.
- (DEValue *)valueByResolvingDependenciesOnType:(DETypeInfo *)typeInfo;

@end

NS_ASSUME_NONNULL_END
