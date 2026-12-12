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

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECompactIdentifierEntry;
@class DECompactIdentifierResolution;
@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

/// Compact identifiers are never shorter than this many hex digits.
D_EXTERN const NSUInteger kDECompactIdentifierMinimumLength;

/// Starts every compact identifier of a resource (e.g. "r2d44b"). It is not a hex digit, so a resource can never be
/// mistaken for a patch or a port, whose compact identifiers are hex only.
D_EXTERN NSString *const kDECompactIdentifierResourcePrefix;

/**
 An immutable snapshot of the identifiers inside a single container (the root or a main component), or of a document's
 resources, which abbreviates each identifier to the shortest lowercase hex prefix that is unique within the snapshot
 (e.g. 3261935207384679246 -> 2d44b8c9e481034e -> 2d44b).

 Patches and ports share one namespace, matching how identifiers are validated to be unique per container.
 Resolution is case-insensitive and never guesses: a prefix matching several identifiers is ambiguous.
 */
D_FINAL_CLASS
@interface DECompactIdentifierRegistry : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Registers the container, its ports, every subpatch and every subpatch port.
+ (instancetype)newWithContainer:(DEPatchContainer *)container;

/**
 Registers the identifiers of resources in a namespace of their own. Their compact identifiers start with
 kDECompactIdentifierResourcePrefix, which resolution requires (case-insensitive).
 */
+ (instancetype)newWithResourceIdentifiers:(NSArray<NSNumber *> *)resourceIdentifiers;

+ (instancetype)newWithEntries:(NSArray<DECompactIdentifierEntry *> *)entries;

@property (nonatomic, readonly) NSUInteger count;

/// Returns nil when the identifier is not registered.
- (nullable NSString *)compactStringForIdentifier:(DEIdentifier)identifier;

/// Returns nil when the identifier is not registered.
- (nullable DECompactIdentifierEntry *)entryForIdentifier:(DEIdentifier)identifier;

- (DECompactIdentifierResolution *)resolveCompactString:(NSString *)compactString;

/// Visits every registered entry once, in registration order.
- (void)enumerateEntries:(void (^NS_NOESCAPE)(DECompactIdentifierEntry *entry, NSString *compactString))block;

@end

NS_ASSUME_NONNULL_END
