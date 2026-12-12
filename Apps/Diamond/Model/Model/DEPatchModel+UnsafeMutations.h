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

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchInstance (UnsafeMutations)

/**
 UNSAFE!
 Be careful when using this, if you specify an identifier that already exists, you can break the graph because of identifier collisions. Use this only after talking with Origami Eng..
 */
- (DEPatchInstance *)unsafe_modelByChangingIdentifier:(DEIdentifier)identifier;

/**
 UNSAFE!
 This method uses ^ (modelByChangingIdentifier) so it's dangerous too, check with Origami Eng.
 */
- (DEPatchInstance *)unsafe_modelReusingIdentifiersFromPatch:(DEPatchModel *)other;

@end

@interface DEComponent (Mutations)

/**
 UNSAFE! This changes a component's prototype, which should not be done.
 Replaces the prototype of self to the replacement.prototype, and the replacement.connectionmodel

 @param replacement DEComponent with the prototype and data to be replaced with.
 @return updated component.
 */
- (instancetype)unsafe_componentByConformingToComponent:(DEComponent *)replacement;

@end

NS_ASSUME_NONNULL_END
