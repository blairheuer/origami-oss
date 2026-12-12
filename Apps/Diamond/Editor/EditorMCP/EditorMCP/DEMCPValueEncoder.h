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

#import <EditorMCP/DEMCPIdentifierNames.h>
#import <Utils/DDefines.h>

@class DECompactIdentifierRegistry;
@class DEPortModel;
@class DEResourceManager;
@class DETypeInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 The read-format JSON for values set on ports (`Docs/plans/OrigamiMCPReadFormat.md`, Values & types). The port's type
 decides how a value shows: a stored value can carry a generic subtype, such as a plain integer for an enum input.
 */
D_FINAL_CLASS
@interface DEMCPValueEncoder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// `identifierRegistry` names layers in Layer values; `resourceRegistry` and `resourceManager` name media resources.
- (instancetype)initWithIdentifierRegistry:(id<DEMCPIdentifierNames>)identifierRegistry
                          resourceRegistry:(DECompactIdentifierRegistry *)resourceRegistry
                           resourceManager:(nullable DEResourceManager *)resourceManager NS_DESIGNATED_INITIALIZER;

/// Nil for values that are never shown: pulses, runtime-only types and unset media.
- (nullable id)JSONForValue:(DEValue *)value port:(DEPortModel *)port;

@end

/// The read-format name of a type: the Editor's (`NSStringFromDEValueType`), with the pairs it has no name for filled in
/// (`Docs/plans/OrigamiMCPReadFormat.md`, Values & types): legacy VEC2 Size is Size, other VEC2 is Position, Text
/// Attributes is JSON. Nil only for Script and Data File, which are not values.
FOUNDATION_EXPORT NSString *_Nullable DEMCPTypeName(DETypeInfo *typeInfo);

/// The inspector's labels for the components of a multi-component type: `X`/`Y`, `W`/`H`, `T`/`R`/`B`/`L`, ….
FOUNDATION_EXPORT NSArray<NSString *> *DEMCPComponentLabels(DETypeInfo *typeInfo, NSUInteger componentCount);

NS_ASSUME_NONNULL_END
