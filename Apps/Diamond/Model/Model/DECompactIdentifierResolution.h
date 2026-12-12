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

#import <Utils/DDefines.h>

@class DECompactIdentifierEntry;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DECompactIdentifierResolutionResolvedMatchHandler)(DECompactIdentifierEntry *entry);
typedef void (^DECompactIdentifierResolutionAmbiguousMatchHandler)(NSArray<DECompactIdentifierEntry *> *candidates);
typedef void (^DECompactIdentifierResolutionNotFoundMatchHandler)(void);
typedef void (^DECompactIdentifierResolutionMalformedMatchHandler)(void);

/// The result of resolving a compact identifier string in a DECompactIdentifierRegistry.
D_FINAL_CLASS
@interface DECompactIdentifierResolution : NSObject <NSCopying>

+ (instancetype)resolvedWithEntry:(DECompactIdentifierEntry *)entry;
+ (instancetype)ambiguousWithCandidates:(NSArray<DECompactIdentifierEntry *> *)candidates;
+ (instancetype)notFound;
+ (instancetype)malformed;

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchResolved:(nullable NS_NOESCAPE DECompactIdentifierResolutionResolvedMatchHandler)resolvedMatchHandler
            ambiguous:(nullable NS_NOESCAPE DECompactIdentifierResolutionAmbiguousMatchHandler)ambiguousMatchHandler
             notFound:(nullable NS_NOESCAPE DECompactIdentifierResolutionNotFoundMatchHandler)notFoundMatchHandler
            malformed:(nullable NS_NOESCAPE DECompactIdentifierResolutionMalformedMatchHandler)malformedMatchHandler;

/// The entry when the string resolved to exactly one, else nil.
- (nullable DECompactIdentifierEntry *)resolvedEntry;

@end

NS_ASSUME_NONNULL_END
