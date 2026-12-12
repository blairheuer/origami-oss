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

#import "DECommentMembership.h"

#import <EditorLib/DECommentPatchViewLayout.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static CGFloat _area(CGRect rect)
{
  return rect.size.width * rect.size.height;
}

@interface DECommentMembership ()
- (instancetype)initWithOrderedPatches:(NSArray<NSNumber *> *)orderedPatches
                       commentsByPatch:(NSDictionary<NSNumber *, NSNumber *> *)commentsByPatch
  NS_DESIGNATED_INITIALIZER;
@end

@implementation DECommentMembership {
  NSArray<NSNumber *> *_orderedPatches;
  NSDictionary<NSNumber *, NSNumber *> *_commentsByPatch;
}

+ (BOOL)commentFrame:(CGRect)commentFrame containsPatchFrame:(CGRect)patchFrame
{
  return CGRectContainsRect(commentFrame, patchFrame);
}

+ (instancetype)membershipWithLayouts:(NSArray<DEPatchViewLayout *> *)layouts
{
  NSArray<DEPatchViewLayout *> *const comments = [layouts filter:^BOOL(DEPatchViewLayout *layout) {
    return DESafeCastToClass(layout, DECommentPatchViewLayout) != nil;
  }];
  NSArray<NSNumber *> *const orderedPatches = [layouts map:^id(DEPatchViewLayout *layout) {
    return @(layout.patch.identifier);
  }];

  NSMutableDictionary<NSNumber *, NSNumber *> *const commentsByPatch = [NSMutableDictionary dictionary];
  for (DEPatchViewLayout *layout in layouts) {
    const CGRect frame = layout.frame;
    const BOOL isComment = DESafeCastToClass(layout, DECommentPatchViewLayout) != nil;
    NSArray<DEPatchViewLayout *> *const containingComments = [comments filter:^BOOL(DEPatchViewLayout *comment) {
      return comment != layout && [self commentFrame:comment.frame containsPatchFrame:frame] &&
        (!isComment || _area(comment.frame) > _area(frame));
    }];
    DEPatchViewLayout *const smallestComment =
      [containingComments reduce:^id(DEPatchViewLayout *smallest, DEPatchViewLayout *comment, NSUInteger idx) {
        return !smallest || _area(comment.frame) < _area(smallest.frame) ? comment : smallest;
      }];
    if (smallestComment) {
      commentsByPatch[@(layout.patch.identifier)] = @(smallestComment.patch.identifier);
    }
  }
  return [[self alloc] initWithOrderedPatches:orderedPatches commentsByPatch:commentsByPatch];
}

- (instancetype)initWithOrderedPatches:(NSArray<NSNumber *> *)orderedPatches
                       commentsByPatch:(NSDictionary<NSNumber *, NSNumber *> *)commentsByPatch
{
  self = [super init];
  if (self) {
    _orderedPatches = [orderedPatches copy];
    _commentsByPatch = [commentsByPatch copy];
  }
  return self;
}

- (DEIdentifier)commentContainingPatch:(DEIdentifier)patch
{
  return _commentsByPatch[@(patch)].unsignedLongLongValue;
}

- (NSArray<NSNumber *> *)patchesInComment:(DEIdentifier)comment
{
  if (comment == DEIdentifierInvalid) {
    return @[];
  }
  return [_orderedPatches filter:^BOOL(NSNumber *patch) {
    return _commentsByPatch[patch].unsignedLongLongValue == comment;
  }];
}

@end

NS_ASSUME_NONNULL_END
