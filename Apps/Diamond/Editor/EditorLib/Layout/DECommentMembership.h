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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEPatchViewLayout;

NS_ASSUME_NONNULL_BEGIN

/**
 Which comment each patch belongs to, with the patch editor's rule. Comments only organize the graph: membership is
 geometric, from the patch layouts (see DEContainerPatchLayouts).
 */
D_FINAL_CLASS
@interface DECommentMembership : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// The patch editor's rule: a comment contains a patch only when the patch is entirely inside the comment.
+ (BOOL)commentFrame:(CGRect)commentFrame containsPatchFrame:(CGRect)patchFrame;

/// `layouts` in the order `patchesInComment:` should list them (usually the patch graph's order).
+ (instancetype)membershipWithLayouts:(NSArray<DEPatchViewLayout *> *)layouts;

/// The smallest comment containing the patch or comment, DEIdentifierInvalid if none. A comment only sits inside a
/// bigger comment, so two comments with the same frame never contain each other.
- (DEIdentifier)commentContainingPatch:(DEIdentifier)patch;

/// The patches and comments whose smallest containing comment is `comment`.
- (NSArray<NSNumber *> *)patchesInComment:(DEIdentifier)comment;

@end

NS_ASSUME_NONNULL_END
