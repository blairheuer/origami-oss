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

#import "NSView+DEAdditions.h"

NS_ASSUME_NONNULL_BEGIN

static id _Nullable _FBLayerOrViewDescendentBFS(id layerOrView,
                                                NSArray * (^childrenOfLayerOrView)(id layerOrView),
                                                BOOL (^testBlock)(id layerOrView, NSUInteger depth, BOOL *ptrStop))
{
  if (!layerOrView || !childrenOfLayerOrView || !testBlock) {
    return nil;
  }
  BOOL stop = NO;
  NSUInteger depth = 0;
  id result = nil;
  NSMutableArray *layersOrViewsInCurrentLevel = [NSMutableArray arrayWithObject:layerOrView];
  NSMutableArray *layersOrViewsInNextLevel = [NSMutableArray array];
  while ([layersOrViewsInCurrentLevel count] > 0) {
    for (id currentLayerOrView in layersOrViewsInCurrentLevel) {
      if (testBlock(currentLayerOrView, depth, &stop)) {
        result = currentLayerOrView;
        break;
      }
      if (stop) {
        break;
      }
      [layersOrViewsInNextLevel addObjectsFromArray:childrenOfLayerOrView(currentLayerOrView)];
    }
    if ((result != nil) || stop) {
      break;
    }
    depth++;
    NSMutableArray *reusableArray = layersOrViewsInCurrentLevel;
    [reusableArray removeAllObjects];
    layersOrViewsInCurrentLevel = layersOrViewsInNextLevel;
    layersOrViewsInNextLevel = reusableArray;
  }
  return stop ? nil : result;
}

CALayer *_Nullable FBLayerDescendantBFS(CALayer *layer,
                                        BOOL (^testBlock)(CALayer *layer, NSUInteger depth, BOOL *ptrStop))
{
  return _FBLayerOrViewDescendentBFS(
    layer,
    ^NSArray<CALayer *> *(CALayer *currentLayer) {
      return [currentLayer sublayers];
    },
    testBlock);
}

NSView *_Nullable FBViewDescendantBFS(NSView *view, BOOL (^testBlock)(NSView *view, NSUInteger depth, BOOL *ptrStop))
{
  return _FBLayerOrViewDescendentBFS(
    view,
    ^NSArray<NSView *> *(NSView *currentView) {
      return [currentView subviews];
    },
    testBlock);
}

@implementation NSView (DEAdditions)

@dynamic backgroundColor;
@dynamic clipsToBounds;

- (void)setNeedsLayout
{
  [self setNeedsLayout:YES];
}

- (NSRect)visibleRectInWindowForRect:(NSRect)rect
{
  CGRect contentRect = self.window.contentLayoutRect;
  CGRect frameInWindow = [self convertRect:rect toView:nil];
  CGRect visibleRect = CGRectIntersection(contentRect, frameInWindow);
  // If we don't get an intersection here just return our original rect
  if (CGRectIsNull(visibleRect)) {
    return rect;
  }
  return [self convertRect:visibleRect fromView:nil];
}

- (CGAffineTransform)affineTransformToView:(NSView *)other
{
  CGRect basis = [self convertRect:(CGRect) { CGPointZero, {1, 1} } toView:other];
  CGAffineTransform t = CGAffineTransformMakeTranslation(basis.origin.x, basis.origin.y);
  t = CGAffineTransformScale(t, basis.size.width, basis.size.height);
  return t;
}

- (NSInteger)debug_recursiveSubviewCount
{
  NSInteger count = 0;
  for (NSView *subview in self.subviews) {
    count += (1 + [subview debug_recursiveSubviewCount]);
  }
  return count;
}

@end

NS_ASSUME_NONNULL_END
