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

#import "DEPatchEditorView+AutoLayout.h"

#import <map>

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLayoutInformation.h>
#import <EditorLib/DEPatchLayoutManager.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <Model/DECommonPatches.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

#import "DECommentPatchView.h"

static BOOL useConnection(DEConnectionModel *connectionModel, DEPatchGraph *patchGraph);

@interface DEPatchEditorView (AutoLayoutPrivate)

- (NSDictionary<NSNumber *, NSValue *> *)patchFramesInWindowForLayoutAnimation;
- (void)animatePatchLayoutFromFramesInWindow:(NSDictionary<NSNumber *, NSValue *> *)frames
                                    duration:(NSTimeInterval)duration;
- (void)prepareConnectionsForPatchLayoutAnimation;
- (void)animatePreparedConnectionsForPatchLayoutWithDuration:(NSTimeInterval)duration;
- (void)cancelPreparedConnectionsForPatchLayoutAnimation;
- (nullable DEInsertionModel *)insertionModelForAutoLayout:(DEInsertionModel *)insertionModel
                                                 selection:(NSArray<NSNumber *> *)selection;

@end

@implementation DEPatchEditorView (AutoLayout)

#pragma mark - auto layout

- (void)autoLayoutPatches:(NSArray<NSNumber *> *)selection
{
  if (selection.count == 0) {
    return;
  }
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  static const NSTimeInterval kDEELKLayoutAnimationDuration = 0.35;
  NSSet<NSNumber *> *selectionSet = [NSSet setWithArray:selection];
  NSDictionary<NSNumber *, NSValue *> *layoutAnimationFrames = [self patchFramesInWindowForLayoutAnimation];
  [self prepareConnectionsForPatchLayoutAnimation];

  // determine legibility score before autolayout
  // don't include comments in the legibility score since they'll "overlap" their contained patches
  NSDictionary<NSString *, NSNumber *> *analysisBefore = [self analyzeLegibility:selectionSet];
  DEInsertionModel *insertionModel = [self.editorInterface currentContainerInsertionModel];
  insertionModel = [self insertionModelForAutoLayout:insertionModel selection:selection];
  if (insertionModel == nil) {
    [self cancelPreparedConnectionsForPatchLayoutAnimation];
    [CATransaction commit];
    NSAlert *alert = [NSAlert new];
    alert.messageText = NSLocalizedString(@"ELK layout failed", @"Tidy Up failure alert title");
    alert.informativeText = NSLocalizedString(@"No patches were moved. Please try again or report the problem.",
                                              @"Tidy Up failure alert explanation");
    [alert runModal];
    return;
  }

  // clear out any needsAutoLayout and force a component update offscreen
  for (NSNumber *patchIdentifier in selection) {
    if (DEPatchView *patchView = [self viewForPatch:patchIdentifier.deIdentifierValue]) {
      [patchView forceOneComponentUpdateEvenOffscreen];
      DEPatchInstance *patch =
        [insertionModel.patch.patchGraph findPatchWithIdentifier:patchIdentifier.deIdentifierValue];
      insertionModel = [insertionModel
        modelByUpdatingSubpatch:[patch modelByApplyingEditorData:[patch.editorData withNeedsAutoLayout:NO]]];
    }
  }

  if (![self.editorInterface.editor insertInsertionModel:insertionModel]) {
    [self cancelPreparedConnectionsForPatchLayoutAnimation];
    [CATransaction commit];
    return;
  }

  // Final view geometry and explicit animations must reach the render server in the same transaction.
  [self.window.contentView layoutSubtreeIfNeeded];
  for (NSNumber *patchIdentifier in layoutAnimationFrames) {
    DEPatchView *patchView = [self viewForPatch:patchIdentifier.deIdentifierValue];
    [patchView reconfigureIfNeeded];
    [patchView layoutSubtreeIfNeeded];
  }
  [self layoutSubtreeIfNeeded];
  [self animatePatchLayoutFromFramesInWindow:layoutAnimationFrames duration:kDEELKLayoutAnimationDuration];
  [self animatePreparedConnectionsForPatchLayoutWithDuration:kDEELKLayoutAnimationDuration];
  [CATransaction commit];

  NSDictionary<NSString *, NSNumber *> *analysisAfter = [self analyzeLegibility:selectionSet];
  [self trackAutolayoutResultWithPatchCount:selection.count beforeResults:analysisBefore afterResults:analysisAfter];
}

- (NSDictionary<NSNumber *, NSValue *> *)patchFramesInWindowForLayoutAnimation
{
  NSMutableDictionary<NSNumber *, NSValue *> *frames = [NSMutableDictionary new];
  for (DEPatchInstance *patch in self.currentContainer.patchGraph.patches) {
    DEPatchView *patchView = [self viewForPatch:patch.identifier];
    if (patchView == nil || patchView.window == nil) {
      continue;
    }
    CALayer *visibleLayer = patchView.layer.presentationLayer ?: patchView.layer;
    CGRect visibleFrame = visibleLayer == nil ? patchView.frame : visibleLayer.frame;
    CGRect frameInWindow = [patchView.superview convertRect:visibleFrame toView:nil];
    frames[@(patch.identifier)] = [NSValue valueWithRect:frameInWindow];
  }
  return [frames copy];
}

- (void)animatePatchLayoutFromFramesInWindow:(NSDictionary<NSNumber *, NSValue *> *)frames
                                    duration:(NSTimeInterval)duration
{
  CAMediaTimingFunction *timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
  for (NSNumber *patchIdentifier in frames) {
    DEPatchView *patchView = [self viewForPatch:patchIdentifier.deIdentifierValue];
    if (patchView == nil || patchView.layer == nil) {
      continue;
    }
    [patchView reconfigureIfNeeded];

    CGRect oldFrame = [patchView.superview convertRect:frames[patchIdentifier].rectValue fromView:nil];
    CGRect newFrame = patchView.frame;
    if (CGRectEqualToRect(oldFrame, newFrame) || CGRectIsEmpty(newFrame)) {
      continue;
    }

    CALayer *layer = patchView.layer;
    CGPoint oldPosition = CGPointMake(oldFrame.origin.x + oldFrame.size.width * layer.anchorPoint.x,
                                      oldFrame.origin.y + oldFrame.size.height * layer.anchorPoint.y);
    CABasicAnimation *positionAnimation = [CABasicAnimation animationWithKeyPath:@"position"];
    positionAnimation.fromValue = [NSValue valueWithPoint:oldPosition];
    positionAnimation.toValue = [NSValue valueWithPoint:layer.position];

    CABasicAnimation *scaleXAnimation = [CABasicAnimation animationWithKeyPath:@"transform.scale.x"];
    scaleXAnimation.fromValue = @(oldFrame.size.width / newFrame.size.width);
    scaleXAnimation.toValue = @(1);

    CABasicAnimation *scaleYAnimation = [CABasicAnimation animationWithKeyPath:@"transform.scale.y"];
    scaleYAnimation.fromValue = @(oldFrame.size.height / newFrame.size.height);
    scaleYAnimation.toValue = @(1);

    CAAnimationGroup *animation = [CAAnimationGroup animation];
    animation.animations = @[ positionAnimation, scaleXAnimation, scaleYAnimation ];
    animation.duration = duration;
    animation.timingFunction = timingFunction;
    [layer addAnimation:animation forKey:@"DEPatchLayoutAnimation"];
  }
}

- (nullable DEInsertionModel *)insertionModelForAutoLayout:(DEInsertionModel *)insertionModel
                                                 selection:(NSArray<NSNumber *> *)selection
{
  if (selection.count == 0) {
    return insertionModel;
  }
  NSMutableArray<NSNumber *> *selectionWithComments = [selection mutableCopy];
  NSSet<NSNumber *> *selectionSet = [NSSet setWithArray:selectionWithComments];
  // determine comments for selection
  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatches = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSMutableDictionary new];
  NSMutableSet<NSNumber *> *checkedPatches = [NSMutableSet new];
  for (NSNumber *patch in selection) {
    // if we've already checked this patch via other patches when looking for their comments, ignore this patch
    if ([checkedPatches containsObject:patch]) {
      continue;
    }
    // ignore selected comment patches in this step, since we don't want to map them to themselves
    if (DECommentPatchView *commentView =
          DESafeCastToClass([self viewForPatch:patch.deIdentifierValue], DECommentPatchView)) {
      continue;
    }
    // determine smallest comment whose patches are all contained in selection
    NSArray<NSNumber *> *commentPatches = [self commentPatchesAroundPatchID:patch.deIdentifierValue];
    CGRect minCommentRect;
    NSNumber *smallestCommentForPatch;
    for (NSNumber *comment in commentPatches) {
      BOOL commentWithAllPatchesSelectedFound = YES;
      const CGRect commentBoundingRect = [self boundingRectOfPatch:comment.deIdentifierValue];
      NSArray<NSNumber *> *patchesInComment = [self patchesForSelectionInRect:commentBoundingRect];
      for (NSNumber *patchInComment in patchesInComment) {
        // don't check comment patches
        DECommentPatchView *potentialCommentView =
          DESafeCastToClass([self viewForPatch:patchInComment.deIdentifierValue], DECommentPatchView);
        if (potentialCommentView == nil) {
          if (![selection containsObject:patchInComment]) {
            commentWithAllPatchesSelectedFound = NO;
            break;
          }
        }
      }
      if (!commentWithAllPatchesSelectedFound) {
        continue;
      }
      if (smallestCommentForPatch == nil ||
          (commentBoundingRect.size.width * commentBoundingRect.size.height <
           minCommentRect.size.width * minCommentRect.size.height)) {
        minCommentRect = commentBoundingRect;
        smallestCommentForPatch = comment;
      }
    }
    if (smallestCommentForPatch != nil) {
      if (commentsToContainedPatches[smallestCommentForPatch] == nil) {
        commentsToContainedPatches[smallestCommentForPatch] = [NSMutableSet new];
      }
      [commentsToContainedPatches[smallestCommentForPatch] addObject:patch];
      patchToSmallestContainingComment[patch] = smallestCommentForPatch;
    }
  }

  // determine comments contained within comments
  // only include the nested bigger comment if all of its patches are contained in selection
  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [commentsToContainedPatches mutableCopy];
  for (NSNumber *commentPatch in commentsToContainedPatches) {
    NSArray<NSNumber *> *commentPatches = [self commentPatchesAroundPatchID:commentPatch.deIdentifierValue];
    NSMutableArray<NSNumber *> *commentPatchesToExclude = [NSMutableArray new];
    for (NSNumber *potentiallyUsedCommentPatch in commentPatches) {
      NSArray<NSNumber *> *patchesInComment =
        [self patchesForSelectionInRect:[self boundingRectOfPatch:potentiallyUsedCommentPatch.deIdentifierValue]];
      for (NSNumber *patch in patchesInComment) {
        // don't check comment patches
        DECommentPatchView *potentialCommentView =
          DESafeCastToClass([self viewForPatch:patch.deIdentifierValue], DECommentPatchView);
        if (potentialCommentView == nil) {
          if (![selectionSet containsObject:patch]) {
            [commentPatchesToExclude addObject:potentiallyUsedCommentPatch];
            break;
          }
        }
      }
    }
    commentPatches = [commentPatches filter:^BOOL(NSNumber *candidateCommentPatch) {
      return ![commentPatchesToExclude containsObject:candidateCommentPatch];
    }];
    commentPatches = [commentPatches sortedArrayUsingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) {
      const CGRect rectFirst = [self boundingRectOfPatch:a.deIdentifierValue];
      const CGRect rectSecond = [self boundingRectOfPatch:b.deIdentifierValue];
      // compare by area
      if (rectFirst.size.width * rectFirst.size.height < rectSecond.size.width * rectSecond.size.height) {
        return NSOrderedAscending;
      } else {
        return NSOrderedDescending;
      }
    }];
    // insert smaller comments before bigger comments
    for (NSUInteger i = 1; i < commentPatches.count; i++) {
      NSNumber *biggerPatch = commentPatches[i];
      const CGRect biggerPatchRect = [self boundingRectOfPatch:biggerPatch.deIdentifierValue];
      for (int j = i - 1; j >= 0; j--) {
        NSNumber *smallerPatch = commentPatches[j];
        const CGRect smallerPatchRect = [self boundingRectOfPatch:smallerPatch.deIdentifierValue];
        if (CGRectIntersectsRect(smallerPatchRect, biggerPatchRect)) {
          if (commentsToContainedPatchesAndComments[biggerPatch] == nil) {
            commentsToContainedPatchesAndComments[biggerPatch] = [NSMutableSet new];
          }
          [commentsToContainedPatchesAndComments[biggerPatch] addObject:smallerPatch];
          if (patchToSmallestContainingComment[smallerPatch] != nil) {
            const CGRect oldBiggerPatchRect =
              [self boundingRectOfPatch:patchToSmallestContainingComment[smallerPatch].deIdentifierValue];
            if (oldBiggerPatchRect.size.width * oldBiggerPatchRect.size.height >
                biggerPatchRect.size.width * biggerPatchRect.size.height) {
              patchToSmallestContainingComment[smallerPatch] = biggerPatch;
            }
          } else {
            patchToSmallestContainingComment[smallerPatch] = biggerPatch;
          }
        }
      }
    }
  }
  // add comments to selection set if not already in it
  NSMutableSet<NSNumber *> *selectionSetWithComments = [NSMutableSet setWithSet:selectionSet];
  for (NSNumber *commentPatch in commentsToContainedPatchesAndComments) {
    if (![selectionSet containsObject:commentPatch]) {
      [selectionWithComments addObject:commentPatch];
      [selectionSetWithComments addObject:commentPatch];
    }
  }

  // ELK depends on measured patch and port geometry. Ensure every selected
  // patch (including comments added above) has current view geometry before
  // reading layoutForPatch: and portLocationsInPatchEditor below.
  for (NSNumber *patchIdentifier in selectionSetWithComments) {
    DEPatchView *patchView = [self viewForPatch:patchIdentifier.deIdentifierValue];
    [patchView forceOneComponentUpdateEvenOffscreen];
    [patchView reconfigureIfNeeded];
    [patchView layoutSubtreeIfNeeded];
  }
  [self layoutSubtreeIfNeeded];

  // autolayout patches and insert the insertionModel
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  for (NSNumber *number in selectionSetWithComments) {
    DEPatchViewLayout *patchLayout = [self layoutForPatch:number.deIdentifierValue];
    selectionAndInfo[number] = [patchLayout patchLayoutInformation];
  }
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  const std::unordered_map<DEIdentifier, CGPoint> &portLocations = [self portLocationsInPatchEditor];
  NSMutableDictionary<NSNumber *, NSValue *> *portOffsetsByID = [NSMutableDictionary new];
  for (NSNumber *patchIdentifier in selectionAndInfo) {
    DEPatchLayoutInformation *information = selectionAndInfo[patchIdentifier];
    NSArray<DEPortModel *> *ports = [information.inputs arrayByAddingObjectsFromArray:information.outputs];
    for (DEPortModel *port in ports) {
      const auto &location = portLocations.find(port.identifier);
      if (location != portLocations.end()) {
        CGPoint graphPosition = [self convertToContentPoint:location->second];
        portOffsetsByID[@(port.identifier)] = [NSValue valueWithPoint:graphPosition - information.position];
      }
    }
  }
  for (DEConnectionModel *c in self.currentContainer.patchGraph.connections) {
    if ([selectionSet containsObject:@(c.fromPatch)] && [selectionSet containsObject:@(c.toPatch)] &&
        useConnection(c, self.currentContainer.patchGraph)) {
      [connections addObject:c];
    }
  }
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [self.patchLayoutManager autoLayoutPatches:selectionAndInfo
                                   connections:[connections copy]
                               portOffsetsByID:portOffsetsByID
         commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
              patchToSmallestContainingComment:patchToSmallestContainingComment];
  if (patchPositions == nil) {
    return nil;
  }
  for (NSNumber *patchIdentifier in patchPositions) {
    DEPatchInstance *patch = [self.currentContainer findPatchWithIdentifier:patchIdentifier.deIdentifierValue];
    patch = [patch modelWithPosition:patchPositions[patchIdentifier].position];
    // if patch is a comment, then resize based on the layout information
    if ([patch.prototype isEqual:DEPatchPrototypeComment]) {
      DECommentPatchView *commentView =
        DESafeCastToClass([self viewForPatch:patchIdentifier.deIdentifierValue], DECommentPatchView);
      CGSize newSize = patchPositions[patchIdentifier].size;
      // note: we multiply height by 2 to support legacy comment sizing code
      newSize.height = newSize.height * 2;
      [commentView setSize:newSize];
    }
    insertionModel = [insertionModel modelByUpdatingSubpatch:patch];
  }

  return insertionModel;
}

static NSString *kDEConnectionsCount = @"connectionsCount";
static NSString *kDEOverlappingPatches = @"overlappingPatches";
static NSString *kDECrossingConnections = @"crossingConnections";
static NSString *kDERightToLeftConnections = @"rightToLeftConnections";

- (NSDictionary<NSString *, NSNumber *> *)analyzeLegibility:(NSSet<NSNumber *> *)selection
{
  // overlapping patches
  int overlappingPatches = 0;
  for (NSNumber *patchIdentifier in selection) {
    DEPatchViewLayout *patchLayout = [self layoutForPatch:patchIdentifier.deIdentifierValue];
    // only consider non-comment patches
    if (![patchLayout.patch isComment]) {
      DEPatchLayoutInformation *patchLayoutInformation = [patchLayout patchLayoutInformation];
      CGRect patchFrame = CGRectMake(patchLayoutInformation.position.x,
                                     patchLayoutInformation.position.y,
                                     patchLayoutInformation.size.width,
                                     patchLayoutInformation.size.height);
      for (NSNumber *otherPatchIdentifier in selection) {
        if (![otherPatchIdentifier isEqualTo:patchIdentifier]) {
          DEPatchViewLayout *patchLayout2 = [self layoutForPatch:otherPatchIdentifier.deIdentifierValue];
          // only consider non-comment patches
          if ([patchLayout2.patch isComment]) {
            DEPatchLayoutInformation *patchLayoutInformation2 = [patchLayout2 patchLayoutInformation];
            CGRect patchFrame2 = CGRectMake(patchLayoutInformation2.position.x,
                                            patchLayoutInformation2.position.y,
                                            patchLayoutInformation2.size.width,
                                            patchLayoutInformation2.size.height);
            if (CGRectIntersectsRect(patchFrame, patchFrame2) && !CGSizeEqualToSize(patchFrame.size, CGSizeZero) &&
                !CGSizeEqualToSize(patchFrame2.size, CGSizeZero)) {
              overlappingPatches++;
            }
          }
        }
      }
    }
  }

  // crossing and right-to-left connections
  // intersecting lines formula follows the formula for line intersection from wikipedia: https://en.wikipedia.org/wiki/Line%E2%80%93line_intersection
  BOOL (^linesIntersect)(CGPoint, CGPoint, CGPoint, CGPoint) =
    ^BOOL(CGPoint line1Start, CGPoint line1End, CGPoint line2Start, CGPoint line2End) {
      const CGFloat x1 = line1Start.x;
      const CGFloat y1 = line1Start.y;
      const CGFloat x2 = line1End.x;
      const CGFloat y2 = line1End.y;
      const CGFloat x3 = line2Start.x;
      const CGFloat y3 = line2Start.y;
      const CGFloat x4 = line2End.x;
      const CGFloat y4 = line2End.y;
      const CGFloat d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4);

      if (d == 0) {
        return NO;
      }

      CGFloat q = (x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4);
      const CGFloat t = q / d;

      q = (x2 - x1) * (y1 - y3) - (y2 - y1) * (x1 - x3);
      const CGFloat u = q / d;

      if (t < 0 || t > 1 || u < 0 || u > 1) {
        return NO;
      }

      return YES;
    };

  int totalSelectedConnections = 0;
  int crossingConnections = 0;
  int rightToLeftConnections = 0;
  const auto &portLocations = [self portLocationsInPatchEditor];
  for (DEConnectionModel *c in self.currentContainer.patchGraph.connections) {
    if ([selection containsObject:@(c.fromPatch)] && [selection containsObject:@(c.toPatch)]) {
      const auto &fromIt = portLocations.find(c.fromPort);
      const auto &toIt = portLocations.find(c.toPort);
      if (fromIt != portLocations.end() && toIt != portLocations.end()) {
        totalSelectedConnections++;
        const CGPoint &from = fromIt->second;
        const CGPoint &to = toIt->second;
        if (to.x < from.x) {
          rightToLeftConnections++;
        }

        for (DEConnectionModel *c2 in self.currentContainer.patchGraph.connections) {
          // only check for intersection if the connections are different, patches for the connections are selected, and connections are from distinct ports and to distinct ports
          if ([selection containsObject:@(c2.fromPatch)] && [selection containsObject:@(c2.toPatch)] &&
              c.fromPort != c2.fromPort && c.toPort != c2.toPort) {
            const auto &fromIt2 = portLocations.find(c2.fromPort);
            const auto &toIt2 = portLocations.find(c2.toPort);
            if (fromIt2 != portLocations.end() && toIt2 != portLocations.end()) {
              const CGPoint &from2 = fromIt2->second;
              const CGPoint &to2 = toIt2->second;
              if (linesIntersect(from, to, from2, to2)) {
                crossingConnections++;
              }
            }
          }
        }
      }
    }
  }

  // create and return results dictionary
  NSMutableDictionary<NSString *, NSNumber *> *result = [NSMutableDictionary new];
  result[kDEConnectionsCount] = [NSNumber numberWithInt:totalSelectedConnections];
  result[kDEOverlappingPatches] = [NSNumber numberWithInt:overlappingPatches];
  result[kDECrossingConnections] = [NSNumber numberWithInt:crossingConnections];
  result[kDERightToLeftConnections] = [NSNumber numberWithInt:rightToLeftConnections];
  return [result copy];
}

- (void)trackAutolayoutResultWithPatchCount:(int)patchesSelected
                              beforeResults:(NSDictionary<NSString *, NSNumber *> *)beforeResults
                               afterResults:(NSDictionary<NSString *, NSNumber *> *)afterResults
{
  NSMutableDictionary<NSString *, id> *userInfo = [NSMutableDictionary new];
  userInfo[@"patches_selected"] = [NSNumber numberWithInt:patchesSelected];
  userInfo[@"connections_count"] = beforeResults[kDEConnectionsCount];
  userInfo[@"before_overlapping_patches"] = beforeResults[kDEOverlappingPatches];
  userInfo[@"before_crossing_connections"] = beforeResults[kDECrossingConnections];
  userInfo[@"before_right_to_left_connections"] = beforeResults[kDERightToLeftConnections];
  userInfo[@"after_overlapping_patches"] = afterResults[kDEOverlappingPatches];
  userInfo[@"after_crossing_connections"] = afterResults[kDECrossingConnections];
  userInfo[@"after_right_to_left_connections"] = afterResults[kDERightToLeftConnections];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.PatchAutoLayout userInfo:userInfo];
  [[DEFalcoAnalytics sharedAnalytics] logPatchAutoLayout:@(patchesSelected)
                                        connectionsCount:beforeResults[kDEConnectionsCount]
                                beforeOverlappingPatches:beforeResults[kDEOverlappingPatches]
                               beforeCrossingConnections:beforeResults[kDECrossingConnections]
                            beforeRightToLeftConnections:beforeResults[kDERightToLeftConnections]
                                 afterOverlappingPatches:afterResults[kDEOverlappingPatches]
                                afterCrossingConnections:afterResults[kDECrossingConnections]
                             afterRightToLeftConnections:afterResults[kDERightToLeftConnections]];
}

#pragma mark - push over

- (NSNumber *)_biggestCommentInComments:(NSArray<NSNumber *> *)comments
{
  // get the biggest comment patch, assuming the comments are nested
  CGSize biggestSize = CGSizeZero;
  NSNumber *biggestCommentIdentifier;
  for (NSNumber *commentPatchIdentifier in comments) {
    CGRect rect = [self boundingRectOfPatch:commentPatchIdentifier.longLongValue];
    if (rect.size.width > biggestSize.width && rect.size.height > biggestSize.height) {
      biggestSize = rect.size;
      biggestCommentIdentifier = commentPatchIdentifier;
    }
  }
  return biggestCommentIdentifier;
}

- (NSNumber *)_smallestCommentInComments:(NSArray<NSNumber *> *)comments
{
  // get the biggest comment patch, assuming the comments are nested
  CGSize smallestSize = CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX);
  NSNumber *smallestCommentIdentifier;
  for (NSNumber *commentPatchIdentifier in comments) {
    CGRect rect = [self boundingRectOfPatch:commentPatchIdentifier.longLongValue];
    if (rect.size.width < smallestSize.width && rect.size.height < smallestSize.height) {
      smallestSize = rect.size;
      smallestCommentIdentifier = commentPatchIdentifier;
    }
  }
  return smallestCommentIdentifier;
}

- (void)moveOverlappingPatchesAfterPatch:(DEIdentifier)currentPatchID
{
  // used to actually move or resize patches and comments
  DEInsertionModel *currentInsertion = [self.editorInterface currentContainerInsertionModel];

  // dictionary of connections in the patch graph
  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  // dictionary of a patch to its biggest comment, used for moving comment groups
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToBiggestComment = [NSMutableDictionary new];
  // dictionary of a patch to all of the comments it is contained in, used for differentiating comment groups
  NSMutableDictionary<NSNumber *, NSArray<NSNumber *> *> *patchToComments = [NSMutableDictionary new];

  // these two variables are used to determine which comments, if any, the newly inserted patch should belong to
  DEConnectionModel *preCurrentPatch;
  NSMutableSet<DEConnectionModel *> *postCurrentPatch = [NSMutableSet new];

  // first build our connections and comments dictionary before moving any patches
  // currentConnections is used as the way to traverse through the graph's connections below
  NSMutableSet<DEConnectionModel *> *currentConnections = [NSMutableSet new];
  for (DEConnectionModel *connectionModel in currentInsertion.patch.patchGraph.connections) {
    // check if the fromPatch is contained in comments
    DEIdentifier fromPatch = connectionModel.fromPatch;
    patchToComments[@(fromPatch)] = [self commentPatchesAroundPatchID:fromPatch];
    if (patchToComments[@(fromPatch)].count > 0) {
      NSNumber *biggestCommentIdentifier = [self _biggestCommentInComments:patchToComments[@(fromPatch)]];
      // now that we have the biggest comment patch, add this patch to the patch to comment dictionary
      if (biggestCommentIdentifier != nil) {
        patchToBiggestComment[@(fromPatch)] = biggestCommentIdentifier;
      }
    }
    // check if the toPatch is contained in comments
    DEIdentifier toPatch = connectionModel.toPatch;
    patchToComments[@(toPatch)] = [self commentPatchesAroundPatchID:toPatch];
    if (patchToComments[@(toPatch)].count > 0) {
      // set the biggest comment patch, assuming the comments are nested
      patchToBiggestComment[@(toPatch)] = [self _biggestCommentInComments:patchToComments[@(toPatch)]];
    }

    // these are used to determine which comment the currentPatchID should be considered a part of
    if (toPatch == currentPatchID) {
      preCurrentPatch = connectionModel;
    }
    if (fromPatch == currentPatchID) {
      [postCurrentPatch addObject:connectionModel];
      // start our currentConnections from the currentPatchID
      [currentConnections addObject:connectionModel];
    }

    // add the connection to the connectionsDictionary
    if (!connectionsDictionary[@(fromPatch)]) {
      connectionsDictionary[@(fromPatch)] = [NSMutableSet new];
    }
    [connectionsDictionary[@(fromPatch)] addObject:connectionModel];
  }

  // if the newly inserted patch extends beyond a comment, it will be considered not in the comment
  // we manually determine which comments the patch should belong to by checking its connections and taking the
  // comment patches containing intersection of the from and the to patches
  if (postCurrentPatch.count > 0) {
    NSSet<NSNumber *> *fromPatchComments = [NSSet setWithArray:patchToComments[@(preCurrentPatch.fromPatch)]];
    NSMutableSet *sharedComments = [NSMutableSet new];
    for (DEConnectionModel *postConnection in postCurrentPatch) {
      DEIdentifier toPatch = postConnection.toPatch;
      for (NSNumber *commentIdentifier in patchToComments[@(toPatch)]) {
        if ([fromPatchComments containsObject:commentIdentifier]) {
          [sharedComments addObject:commentIdentifier];
        }
      }
    }
    // now we have our set of shared comments, find the biggest and set it
    NSNumber *biggestCommentIdentifierContainingAllPatches = [self _biggestCommentInComments:sharedComments.allObjects];
    if (biggestCommentIdentifierContainingAllPatches != nil) {
      patchToBiggestComment[@(currentPatchID)] = biggestCommentIdentifierContainingAllPatches;
      patchToComments[@(currentPatchID)] = [sharedComments allObjects];
    }
  }
  // if the newly inserted patch came after a comment and is not contained in that comment
  // then push the inserted patch over until it is outside of the comment
  if (patchToBiggestComment[@(preCurrentPatch.fromPatch)] != nil) {
    NSSet<NSNumber *> *fromComments = [NSSet setWithArray:patchToComments[@(preCurrentPatch.fromPatch)]];
    NSSet<NSNumber *> *toComments = [NSSet setWithArray:patchToComments[@(currentPatchID)]];
    NSMutableSet *commentsInFromCommentsNotInToComments = [fromComments mutableCopy];
    [commentsInFromCommentsNotInToComments minusSet:toComments];
    // get the biggest comment that the fromPatch is a part of that currentPatch is not a part of
    NSNumber *biggestCommentExcludingToPatch =
      [self _biggestCommentInComments:commentsInFromCommentsNotInToComments.allObjects];
    std::map<DEIdentifier, CGPoint> arrangementPositions =
      patchPositions([NSArray arrayWithObject:@(currentPatchID)], self.currentContainer, nullptr);
    CGRect currentRect =
      [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingToPatch.longLongValue]];
    CGPoint nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:currentPatchID]].origin.x, 0};
    // move the patch over if necessary
    if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
      CGPoint delta = roundPatchPosition(
        currentRect.origin + CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) - nextPosition);
      // don't change the y position of the patches we're moving
      delta.y = 0;
      currentInsertion = [currentInsertion
        insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
      [self.editorInterface.editor insertInsertionModel:currentInsertion];
    }
  }

  // find all "leftwards" edges to ignore
  NSSet<DEConnectionModel *> *leftwardsConnections = [self _leftwardsConnectionsWithReference:currentPatchID
                                                                                  connections:connectionsDictionary];

  // loop through connections and push patches and comments over or resize comments as necessary
  BOOL movedPatches = NO;
  while (currentConnections.count > 0) {
    // the connections to check on the next iteration
    NSMutableSet<DEConnectionModel *> *nextIterationConnections = [NSMutableSet new];

    // essentially a BFS
    for (DEConnectionModel *currentConnection in currentConnections) {
      // skip if this connection is part of a leftwards connection
      if ([leftwardsConnections containsObject:currentConnection]) {
        continue;
      }
      DEIdentifier fromPatch = currentConnection.fromPatch;
      DEIdentifier toPatch = currentConnection.toPatch;
      // case 1: only toPatch is contained in a comment patch
      if (patchToBiggestComment[@(toPatch)] != nil && patchToBiggestComment[@(fromPatch)] == nil) {
        NSNumber *commentIdentifier = patchToBiggestComment[@(toPatch)];
        // move the patch as a whole
        NSArray<NSNumber *> *patchesInComment =
          [self patchesForSelectionInCommentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]];
        std::map<DEIdentifier, CGPoint> arrangementPositions =
          patchPositions([patchesInComment arrayByAddingObject:commentIdentifier], self.currentContainer, nullptr);
        // if the fromPatch is contained in arrangementPositions, remove it because we don't want to move it if it has been "pushed into" the comment
        arrangementPositions.erase(fromPatch);
        CGRect currentRect = [self convertToContentRect:[self boundingRectOfPatch:fromPatch]];
        CGPoint nextPosition =
          CGPoint {[self convertToContentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]].origin.x, 0};
        // move the comment over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(
            currentRect.origin + CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) - nextPosition);
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // since patches contained in a comment move together, traverse the next connections until we "leave" the comment
          // this gives us our next set of connections to consider in the BFS
          NSSet<DEConnectionModel *> *nextConnections = connectionsDictionary[@(toPatch)];
          while (nextConnections.count > 0) {
            NSSet<DEConnectionModel *> *nextNextConnections = [NSSet new];
            for (DEConnectionModel *nextConnection in nextConnections) {
              // if the to patch is not in a comment, add it to nextIterationConnections
              if (!patchToBiggestComment[@(nextConnection.toPatch)]) {
                [nextIterationConnections addObject:nextConnection];
              }
              // if the to patch is in a separate comment, add it to nextIterationConnections
              else if (![patchToBiggestComment[@(nextConnection.toPatch)] isEqual:patchToBiggestComment[@(toPatch)]]) {
                [nextIterationConnections addObject:nextConnection];
              }
              // if the to patch is in the same comment, skip and traverse the next connections
              else {
                nextNextConnections =
                  [nextNextConnections setByAddingObjectsFromSet:connectionsDictionary[@(nextConnection.toPatch)]];
              }
            }
            nextConnections = nextNextConnections.copy;
          }
        }
      }
      // case 2: only fromPatch is contained in a comment patch
      else if (patchToBiggestComment[@(fromPatch)] != nil && patchToBiggestComment[@(toPatch)] == nil) {
        NSNumber *commentIdentifier = patchToBiggestComment[@(fromPatch)];
        std::map<DEIdentifier, CGPoint> arrangementPositions =
          patchPositions([NSArray arrayWithObject:@(toPatch)], self.currentContainer, nullptr);
        CGRect currentRect = [self convertToContentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]];
        CGPoint nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};
        // move the patch over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(
            currentRect.origin + CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) - nextPosition);
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // since the to patch is not in a comment, we can just get its next connections
          for (DEConnectionModel *nextConnection in connectionsDictionary[@(toPatch)]) {
            [nextIterationConnections addObject:nextConnection];
          }
        }
      }
      // case 3: fromPatch and toPatch are both not contained in a comment patch, or both contained in comment patches
      else {
        CGRect currentRect;
        NSSet<NSNumber *> *fromComments = [NSSet setWithArray:patchToComments[@(fromPatch)]];
        NSSet<NSNumber *> *toComments = [NSSet setWithArray:patchToComments[@(toPatch)]];
        // if the from and to patches are in the same comments, just consider the patches themselves
        if ([fromComments isEqualToSet:toComments]) {
          currentRect = [self convertToContentRect:[self boundingRectOfPatch:fromPatch]];
        }
        // if fromPatch and toPatch are in comments and have different comment counts
        // then consider fromPatch to be fromPatch's biggest comment that toPatch is not part of
        else {
          // get the biggest comment of fromPatch that toPatch is not a part of
          NSMutableSet *commentsInFromCommentsNotInToComments = [fromComments mutableCopy];
          [commentsInFromCommentsNotInToComments minusSet:toComments];
          NSNumber *biggestCommentExcludingToPatch =
            [self _biggestCommentInComments:commentsInFromCommentsNotInToComments.allObjects];

          if (biggestCommentExcludingToPatch != nil) {
            currentRect =
              [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingToPatch.longLongValue]];
          } else {
            currentRect = [self convertToContentRect:[self boundingRectOfPatch:fromPatch]];
          }
        }
        std::map<DEIdentifier, CGPoint> arrangementPositions;
        CGPoint nextPosition;
        // get the biggest comment of toPatch that fromPatch is not a part of
        NSMutableSet *commentsInToCommentsNotInFromComments = [toComments mutableCopy];
        [commentsInToCommentsNotInFromComments minusSet:fromComments];
        NSNumber *biggestCommentExcludingFromPatch =
          [self _biggestCommentInComments:commentsInToCommentsNotInFromComments.allObjects];
        // if toPatch is part of a comment, we want to move the comment
        if (biggestCommentExcludingFromPatch != nil) {
          NSArray<NSNumber *> *patchesInComment = [self
            patchesForSelectionInCommentRect:[self boundingRectOfPatch:biggestCommentExcludingFromPatch.longLongValue]];
          arrangementPositions = patchPositions(
            [patchesInComment arrayByAddingObject:biggestCommentExcludingFromPatch], self.currentContainer, nullptr);
          // if the fromPatch is contained in arrangementPositions, remove it because we don't want to move it if it has been "pushed into" the comment
          arrangementPositions.erase(fromPatch);
          nextPosition = CGPoint {
            [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingFromPatch.longLongValue]]
              .origin.x,
            0};
        }
        // otherwise, toPatch should just be moved alone
        else {
          arrangementPositions = patchPositions([NSArray arrayWithObject:@(toPatch)], self.currentContainer, nullptr);
          nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};
        }
        // move the comment or patch over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(
            currentRect.origin + CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) - nextPosition);
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // if the toPatch was part of a comment but now is not contained in the comment, resize that comment to account for the movement
          NSSet<NSNumber *> *toPatchOriginalComments = [NSSet setWithArray:patchToComments[@(toPatch)]];
          NSSet<NSNumber *> *toPatchNewComments = [NSSet setWithArray:[self commentPatchesAroundPatchID:toPatch]];
          if (patchToComments[@(toPatch)].count > 0 && ![toPatchOriginalComments isEqual:toPatchNewComments]) {
            // find the comments the toPatch has left by moving over
            NSMutableSet<NSNumber *> *commentsLeft = [toPatchOriginalComments mutableCopy];
            [commentsLeft minusSet:toPatchNewComments];
            // for the comments the toPatch has left by moving over, adjust their sizes
            for (NSNumber *commentLeft in commentsLeft) {
              if (DECommentPatchView *commentView =
                    DESafeCastToClass([self viewForPatch:commentLeft.longLongValue], DECommentPatchView)) {
                [commentView addWidth:delta.x];
              }
            }
          }
          // get the connections for the next iteration
          for (DEConnectionModel *nextConnection in connectionsDictionary[@(toPatch)]) {
            [nextIterationConnections addObject:nextConnection];
          }
        }
      }
    }

    currentConnections = nextIterationConnections;
  }

  if (movedPatches) {
    [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.MovedPatchesToMakeRoom];
    [[DEFalcoAnalytics sharedAnalytics] logMovedPatchesToMakeRoom];
  }
}

static BOOL useConnectionSide(DEPatchInstance *_Nonnull const patchInstance, DEPortModel *_Nonnull const port)
{
  // Patch must be a graph patch
  return patchInstance.type == DEPatchTypeNormal
    // Patch must not be hidden.
    && !patchInstance.editorData.hidden
    // Port must not be hidden.
    && !port.editorData.hidden;
}

static BOOL useConnection(DEConnectionModel *const connectionModel, DEPatchGraph *const patchGraph)
{
  // Check from side of connection.
  {
    const DEIdentifier fromPatchID = connectionModel.fromPatch;
    DEPatchInstance *fromPatchInstance = [patchGraph findPatchWithIdentifier:fromPatchID];
    if (!fromPatchInstance) {
      DECReportMustFix(@"Unable to find from patch instance %llu for connection.", fromPatchID);
      return NO;
    }
    const DEIdentifier fromPortID = connectionModel.fromPort;
    DEPortModel *const fromPort = [fromPatchInstance findOutputPort:fromPortID];
    if (!fromPort) {
      DECReportMustFix(@"Unable to find to from port %llu for connection.", fromPortID);
      return NO;
    }
    if (!useConnectionSide(fromPatchInstance, fromPort)) {
      return NO;
    }
  }

  // Check to side of connection.
  {
    const DEIdentifier toPatchID = connectionModel.toPatch;
    DEPatchInstance *toPatchInstance = [patchGraph findPatchWithIdentifier:toPatchID];
    if (!toPatchInstance) {
      DECReportMustFix(@"Unable to find to patch instance %llu for connection.", toPatchID);
      return NO;
    }
    const DEIdentifier toPortID = connectionModel.toPort;
    DEPortModel *const toPort = [toPatchInstance findInputPort:toPortID];
    if (!toPort) {
      DECReportMustFix(@"Unable to find to port %llu for connection.", toPortID);
      return NO;
    }
    if (!useConnectionSide(toPatchInstance, toPort)) {
      return NO;
    }
  }

  return YES;
}

- (void)moveOverlappingPatchesBeforePatch:(DEIdentifier)currentPatchID
{
  // used to actually move or resize patches and comments
  DEInsertionModel *currentInsertion = [self.editorInterface currentContainerInsertionModel];

  // dictionary of connections in the patch graph
  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  // dictionary of connections for finding loops
  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *loopCheckConnectionsDictionary =
    [NSMutableDictionary new];
  // dictionary of a patch to its biggest comment, used for moving comment groups
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToBiggestComment = [NSMutableDictionary new];
  // dictionary of a patch to all of the comments it is contained in, used for differentiating comment groups
  NSMutableDictionary<NSNumber *, NSArray<NSNumber *> *> *patchToComments = [NSMutableDictionary new];

  // these two variables are used to determine which comments, if any, the newly inserted patch should belong to
  DEConnectionModel *preCurrentPatch;
  DEConnectionModel *postCurrentPatch;

  // first build our connections and comments dictionary before moving any patches
  // currentConnections is used as the way to traverse through the graph's connections below
  NSMutableSet<DEConnectionModel *> *currentConnections = [NSMutableSet new];
  for (DEConnectionModel *connectionModel in currentInsertion.patch.patchGraph.connections) {
    // Make sure that we want to consider this connection. Will ignore connections to/from layers and hidden patches/ports.
    if (!useConnection(connectionModel, currentInsertion.patch.patchGraph)) {
      continue;
    }

    // check if the toPatch is contained in comments
    DEIdentifier fromPatch = connectionModel.fromPatch;
    patchToComments[@(fromPatch)] = [self commentPatchesAroundPatchID:fromPatch];
    if (patchToComments[@(fromPatch)].count > 0) {
      NSNumber *biggestCommentIdentifier = [self _biggestCommentInComments:patchToComments[@(fromPatch)]];
      // now that we have the biggest comment patch, add this patch to the patch to comment dictionary
      if (biggestCommentIdentifier != nil) {
        patchToBiggestComment[@(fromPatch)] = biggestCommentIdentifier;
      }
    }
    // check if the toPatch is contained in comments
    DEIdentifier toPatch = connectionModel.toPatch;
    patchToComments[@(toPatch)] = [self commentPatchesAroundPatchID:toPatch];
    if (patchToComments[@(toPatch)].count > 0) {
      // set the biggest comment patch, assuming the comments are nested
      patchToBiggestComment[@(toPatch)] = [self _biggestCommentInComments:patchToComments[@(toPatch)]];
    }

    // these are used to determine which comment the currentPatchID should be considered a part of
    if (toPatch == currentPatchID) {
      preCurrentPatch = connectionModel;
      [currentConnections addObject:connectionModel];
    }
    if (fromPatch == currentPatchID) {
      postCurrentPatch = connectionModel;
      // start our currentConnections from the currentPatchID
    }

    // add the connection to the connectionsDictionary
    if (!connectionsDictionary[@(toPatch)]) {
      connectionsDictionary[@(toPatch)] = [NSMutableSet new];
    }
    if (!loopCheckConnectionsDictionary[@(fromPatch)]) {
      loopCheckConnectionsDictionary[@(fromPatch)] = [NSMutableSet new];
    }
    [connectionsDictionary[@(toPatch)] addObject:connectionModel];
    [loopCheckConnectionsDictionary[@(fromPatch)] addObject:connectionModel];
  }

  // if the newly inserted patch extends beyond a comment, it will be considered not in the comment
  // we manually determine which comments the patch should belong to by checking its connections and taking the
  // comment patches containing intersection of the from and the to patches
  if (postCurrentPatch != nil) {
    NSSet<NSNumber *> *fromPatchComments = [NSSet setWithArray:patchToComments[@(preCurrentPatch.fromPatch)]];
    NSMutableSet *sharedComments = [NSMutableSet new];
    DEIdentifier toPatch = postCurrentPatch.toPatch;
    for (NSNumber *commentIdentifier in patchToComments[@(toPatch)]) {
      if ([fromPatchComments containsObject:commentIdentifier]) {
        [sharedComments addObject:commentIdentifier];
      }
    }
    // now we have our set of shared comments, find the biggest and set it
    NSNumber *biggestCommentIdentifierContainingAllPatches = [self _biggestCommentInComments:sharedComments.allObjects];
    if (biggestCommentIdentifierContainingAllPatches != nil) {
      patchToBiggestComment[@(currentPatchID)] = biggestCommentIdentifierContainingAllPatches;
      patchToComments[@(currentPatchID)] = [sharedComments allObjects];
    }
  }
  // if the newly inserted patch came before a comment and is not contained in that comment
  // then push the inserted patch left until it is outside of the comment
  if (patchToBiggestComment[@(postCurrentPatch.toPatch)] != nil) {
    NSSet<NSNumber *> *toComments = [NSSet setWithArray:patchToComments[@(postCurrentPatch.toPatch)]];
    NSSet<NSNumber *> *currentComments = [NSSet setWithArray:patchToComments[@(currentPatchID)]];
    NSMutableSet *commentsInCurrentCommentsNotInToComments = [toComments mutableCopy];
    [commentsInCurrentCommentsNotInToComments minusSet:currentComments];
    // get the biggest comment that the fromPatch is a part of that currentPatch is not a part of
    NSNumber *biggestCommentExcludingCurrentPatch =
      [self _biggestCommentInComments:commentsInCurrentCommentsNotInToComments.allObjects];
    if (biggestCommentExcludingCurrentPatch != nil) {
      std::map<DEIdentifier, CGPoint> arrangementPositions =
        patchPositions([NSArray arrayWithObject:@(currentPatchID)], self.currentContainer, nullptr);
      CGRect currentRect = [self convertToContentRect:[self boundingRectOfPatch:currentPatchID]];
      CGPoint nextPosition = CGPoint {
        [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingCurrentPatch.longLongValue]]
          .origin.x,
        0};
      // move the patch over if necessary
      if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
        CGPoint delta = roundPatchPosition(CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) -
                                           (nextPosition - currentRect.origin));
        delta.x = -delta.x;
        // don't change the y position of the patches we're moving
        delta.y = 0;
        currentInsertion = [currentInsertion
          insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
        [self.editorInterface.editor insertInsertionModel:currentInsertion];
      }
    }
  }

  // find all leftwards edges to ignore
  NSSet<DEConnectionModel *> *leftwardsConnections =
    [self _leftwardsConnectionsWithReference:currentPatchID connections:loopCheckConnectionsDictionary];

  // loop through connections and push patches and comments over or resize comments as necessary
  BOOL movedPatches = NO;
  while (currentConnections.count > 0) {
    // the connections to check on the next iteration
    NSMutableSet<DEConnectionModel *> *nextIterationConnections = [NSMutableSet new];

    // essentially a BFS
    for (DEConnectionModel *currentConnection in currentConnections) {
      // skip if this connection is part of a leftwards connection
      if ([leftwardsConnections containsObject:currentConnection]) {
        continue;
      }
      DEIdentifier fromPatch = currentConnection.fromPatch;
      DEIdentifier toPatch = currentConnection.toPatch;
      // case 1: only fromPatch is contained in a comment patch
      if (patchToBiggestComment[@(fromPatch)] != nil && patchToBiggestComment[@(toPatch)] == nil) {
        NSNumber *commentIdentifier = patchToBiggestComment[@(fromPatch)];
        // move the patch as a whole
        NSArray<NSNumber *> *patchesInComment =
          [self patchesForSelectionInCommentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]];
        std::map<DEIdentifier, CGPoint> arrangementPositions =
          patchPositions([patchesInComment arrayByAddingObject:commentIdentifier], self.currentContainer, nullptr);
        // if the toPatch is contained in arrangementPositions, remove it because we don't want to move it if it has been "pushed into" the comment
        arrangementPositions.erase(toPatch);
        CGRect currentRect = [self convertToContentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]];
        CGPoint nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};
        // move the comment over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) -
                                             (nextPosition - currentRect.origin));
          delta.x = -delta.x;
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // since patches contained in a comment move together, traverse the next connections until we "leave" the comment
          // this gives us our next set of connections to consider in the BFS
          NSSet<DEConnectionModel *> *nextConnections = connectionsDictionary[@(toPatch)];
          while (nextConnections.count > 0) {
            NSSet<DEConnectionModel *> *nextNextConnections = [NSSet new];
            for (DEConnectionModel *nextConnection in nextConnections) {
              // if the from patch is not in a comment, add it to nextIterationConnections
              if (!patchToBiggestComment[@(nextConnection.fromPatch)]) {
                [nextIterationConnections addObject:nextConnection];
              }
              // if the from patch is in a separate comment, add it to nextIterationConnections
              else if (![patchToBiggestComment[@(nextConnection.fromPatch)]
                         isEqual:patchToBiggestComment[@(fromPatch)]]) {
                [nextIterationConnections addObject:nextConnection];
              }
              // if the from patch is in the same comment, skip and traverse the next connections
              else {
                nextNextConnections =
                  [nextNextConnections setByAddingObjectsFromSet:connectionsDictionary[@(nextConnection.fromPatch)]];
              }
            }
            nextConnections = nextNextConnections.copy;
          }
        }
      }
      // case 2: only toPatch is contained in a comment patch
      else if (patchToBiggestComment[@(toPatch)] != nil && patchToBiggestComment[@(fromPatch)] == nil) {
        NSNumber *commentIdentifier = patchToBiggestComment[@(toPatch)];
        std::map<DEIdentifier, CGPoint> arrangementPositions =
          patchPositions([NSArray arrayWithObject:@(fromPatch)], self.currentContainer, nullptr);
        CGRect currentRect = [self convertToContentRect:[self boundingRectOfPatch:fromPatch]];
        CGPoint nextPosition =
          CGPoint {[self convertToContentRect:[self boundingRectOfPatch:commentIdentifier.longLongValue]].origin.x, 0};
        // move the patch over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) -
                                             (nextPosition - currentRect.origin));
          delta.x = -delta.x;
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // since the to patch is not in a comment, we can just get its next connections
          for (DEConnectionModel *nextConnection in connectionsDictionary[@(fromPatch)]) {
            [nextIterationConnections addObject:nextConnection];
          }
        }
      }
      // case 3: fromPatch and toPatch are both not contained in a comment patch, or both contained in comment patches
      else {
        CGRect currentRect;
        CGPoint nextPosition;
        NSSet<NSNumber *> *fromComments = [NSSet setWithArray:patchToComments[@(fromPatch)]];
        NSSet<NSNumber *> *toComments = [NSSet setWithArray:patchToComments[@(toPatch)]];
        // if the from and to patches are in the same comments, just consider the patches themselves
        if ([fromComments isEqualToSet:toComments]) {
          nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};
        }
        // if fromPatch and toPatch are in comments and have different comment counts
        // then consider fromPatch to be fromPatch's biggest comment that toPatch is not part of
        else {
          // get the biggest comment of toPatch that fromPatch is not a part of
          NSMutableSet *commentsInToCommentsNotInFromComments = [toComments mutableCopy];
          [commentsInToCommentsNotInFromComments minusSet:fromComments];
          NSNumber *biggestCommentExcludingFromPatch =
            [self _biggestCommentInComments:commentsInToCommentsNotInFromComments.allObjects];

          if (biggestCommentExcludingFromPatch != nil) {
            nextPosition = CGPoint {
              [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingFromPatch.deIdentifierValue]]
                .origin.x,
              0};
          } else {
            nextPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};
          }
        }
        std::map<DEIdentifier, CGPoint> arrangementPositions;
        // get the biggest comment of fromPatch that toPatch is not a part of
        NSMutableSet *commentsInFromCommentsNotInToComments = [fromComments mutableCopy];
        [commentsInFromCommentsNotInToComments minusSet:toComments];
        NSNumber *biggestCommentExcludingToPatch =
          [self _biggestCommentInComments:commentsInFromCommentsNotInToComments.allObjects];
        // if fromPatch is part of a comment, we want to move the comment
        if (biggestCommentExcludingToPatch != nil) {
          NSArray<NSNumber *> *patchesInComment = [self
            patchesForSelectionInCommentRect:[self
                                               boundingRectOfPatch:biggestCommentExcludingToPatch.deIdentifierValue]];
          arrangementPositions = patchPositions(
            [patchesInComment arrayByAddingObject:biggestCommentExcludingToPatch], self.currentContainer, nullptr);
          // if the toPatch is contained in arrangementPositions, remove it because we don't want to move it if it has been "pushed into" the comment
          arrangementPositions.erase(toPatch);
          currentRect =
            [self convertToContentRect:[self boundingRectOfPatch:biggestCommentExcludingToPatch.deIdentifierValue]];
        }
        // otherwise, fromPatch should just be moved alone
        else {
          arrangementPositions = patchPositions([NSArray arrayWithObject:@(fromPatch)], self.currentContainer, nullptr);
          currentRect = [self convertToContentRect:[self boundingRectOfPatch:fromPatch]];
        }
        // move the comment or patch over if necessary
        if (currentRect.origin.x + currentRect.size.width + kDEPaddingForClickableSpace > nextPosition.x) {
          CGPoint delta = roundPatchPosition(CGPointMake(currentRect.size.width + kDEPaddingForClickableSpace, 0) -
                                             (nextPosition - currentRect.origin));
          delta.x = -delta.x;
          // don't change the y position of the patches we're moving
          delta.y = 0;
          currentInsertion = [currentInsertion
            insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
          movedPatches = YES;
          [self.editorInterface.editor insertInsertionModel:currentInsertion];
          // if the fromPatch was part of a comment but now is not contained in the comment, resize that comment to account for the movement
          NSSet<NSNumber *> *fromPatchOriginalComments = [NSSet setWithArray:patchToComments[@(fromPatch)]];
          NSSet<NSNumber *> *fromPatchNewComments = [NSSet setWithArray:[self commentPatchesAroundPatchID:fromPatch]];
          if (patchToComments[@(fromPatch)].count > 0 && ![fromPatchOriginalComments isEqual:fromPatchNewComments]) {
            // find the comments the toPatch has left by moving over
            NSMutableSet<NSNumber *> *commentsLeft = [fromPatchOriginalComments mutableCopy];
            [commentsLeft minusSet:fromPatchNewComments];
            // for the comments the toPatch has left by moving over, adjust their sizes
            for (NSNumber *commentLeft in commentsLeft) {
              if (DECommentPatchView *commentView =
                    DESafeCastToClass([self viewForPatch:commentLeft.deIdentifierValue], DECommentPatchView)) {
                [commentView addWidth:-delta.x];
                arrangementPositions =
                  patchPositions([NSArray arrayWithObject:commentLeft], self.currentContainer, nullptr);
                currentInsertion = [currentInsertion
                  insertionModelWithPatch:applyPatchDraggingDelta(currentInsertion.patch, arrangementPositions, delta)];
                [self.editorInterface.editor insertInsertionModel:currentInsertion];
              }
            }
          }
          // get the connections for the next iteration
          for (DEConnectionModel *nextConnection in connectionsDictionary[@(fromPatch)]) {
            [nextIterationConnections addObject:nextConnection];
          }
        }
        // if the fromPatch was part of a comment but now is not contained in the comment, resize that comment to account for the movement
        else {
          NSSet<NSNumber *> *fromPatchOriginalComments = [NSSet setWithArray:patchToComments[@(fromPatch)]];
          NSSet<NSNumber *> *fromPatchNewComments = [NSSet setWithArray:[self commentPatchesAroundPatchID:fromPatch]];
          if (patchToComments[@(fromPatch)].count > 0 && ![fromPatchOriginalComments isEqual:fromPatchNewComments]) {
            // find the comments the toPatch has left by moving over
            NSMutableSet<NSNumber *> *commentsLeft = [fromPatchOriginalComments mutableCopy];
            [commentsLeft minusSet:fromPatchNewComments];
            // determine the resize amount: biggest comment not including commentsLeft
            NSMutableSet<NSNumber *> *commentsRemaining = [fromPatchOriginalComments mutableCopy];
            [commentsRemaining minusSet:commentsLeft];
            NSNumber *biggestCommentRemaining = [self _biggestCommentInComments:commentsRemaining.allObjects];
            currentRect =
              [self convertToContentRect:[self boundingRectOfPatch:biggestCommentRemaining.deIdentifierValue]];
            nextPosition =
              [self
                convertToContentRect:[self boundingRectOfPatch:[self _smallestCommentInComments:commentsLeft.allObjects]
                                                                 .deIdentifierValue]]
                .origin;
            CGPoint delta =
              roundPatchPosition(nextPosition - CGPointMake(currentRect.origin.x - kDEPaddingForClickableSpace, 0));
            CGPoint movementDelta = delta;
            movementDelta.x = -movementDelta.x;
            movementDelta.y = 0;
            // for the comments the toPatch has left by moving over, adjust their sizes
            for (NSNumber *commentLeft in commentsLeft) {
              if (DECommentPatchView *commentView =
                    DESafeCastToClass([self viewForPatch:commentLeft.deIdentifierValue], DECommentPatchView)) {
                [commentView addWidth:delta.x];
                arrangementPositions =
                  patchPositions([NSArray arrayWithObject:commentLeft], self.currentContainer, nullptr);
                currentInsertion = [currentInsertion
                  insertionModelWithPatch:applyPatchDraggingDelta(
                                            currentInsertion.patch, arrangementPositions, movementDelta)];
                [self.editorInterface.editor insertInsertionModel:currentInsertion];
              }
            }
          }
          // get the connections for the next iteration
          for (DEConnectionModel *nextConnection in connectionsDictionary[@(fromPatch)]) {
            [nextIterationConnections addObject:nextConnection];
          }
        }
      }
    }

    currentConnections = nextIterationConnections;
  }

  if (movedPatches) {
    [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.MovedPatchesToMakeRoom];
    [[DEFalcoAnalytics sharedAnalytics] logMovedPatchesToMakeRoom];
  }
}

- (NSSet<DEConnectionModel *> *)
  _leftwardsConnectionsWithReference:(DEIdentifier)currentPatchID
                         connections:
                           (NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *)connectionsDictionary
{
  NSMutableSet<DEConnectionModel *> *leftwardsConnections = [NSMutableSet new];

  // potential leftwards looped connections are those where fromPatch.x > toPatch.x
  for (NSNumber *fromPatchIdentifier in connectionsDictionary) {
    for (DEConnectionModel *connection in connectionsDictionary[fromPatchIdentifier]) {
      DEIdentifier fromPatch = connection.fromPatch;
      DEIdentifier toPatch = connection.toPatch;
      CGPoint fromPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:fromPatch]].origin.x, 0};
      CGPoint toPosition = CGPoint {[self convertToContentRect:[self boundingRectOfPatch:toPatch]].origin.x, 0};

      if (fromPosition.x > toPosition.x) {
        [leftwardsConnections addObject:connection];
      }
    }
  }

  return [leftwardsConnections copy];
}

@end
