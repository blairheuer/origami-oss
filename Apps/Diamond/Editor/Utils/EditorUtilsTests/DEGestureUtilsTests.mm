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

#import <XCTest/XCTest.h>

#import <AppKit/AppKit.h>
#import <EditorUtils/DEGestureUtils.h>

#pragma mark - Test Class

@interface DEGestureUtilsTests : XCTestCase
@end

@implementation DEGestureUtilsTests

#pragma mark - DEGestureStateName Tests

- (void)testGestureStateName_MapsAllRecognizedStatesToDistinctHumanReadableNames
{
  // Validates the behavioral contract: DEGestureStateName must provide a unique,
  // human-readable name for every valid NSGestureRecognizerState. This is critical
  // for logging and debugging gesture recognizer behavior in the editor.
  NSDictionary<NSNumber *, NSString *> *expectedMappings = @{
    @(NSGestureRecognizerStatePossible) : @"Possible",
    @(NSGestureRecognizerStateBegan) : @"Began",
    @(NSGestureRecognizerStateChanged) : @"Changed",
    @(NSGestureRecognizerStateEnded) : @"Ended",
    @(NSGestureRecognizerStateCancelled) : @"Cancelled",
    @(NSGestureRecognizerStateFailed) : @"Failed",
  };

  NSMutableSet<NSString *> *seenNames = [NSMutableSet set];
  for (NSNumber *stateNum in expectedMappings) {
    NSGestureRecognizerState state = (NSGestureRecognizerState)[stateNum integerValue];
    NSString *name = DEGestureStateName(state);

    XCTAssertEqualObjects(name,
                          expectedMappings[stateNum],
                          @"State %ld should map to '%@' for debug logging",
                          (long)state,
                          expectedMappings[stateNum]);
    XCTAssertFalse([seenNames containsObject:name],
                   @"State name '%@' must be unique across all states to avoid ambiguous logs",
                   name);
    [seenNames addObject:name];
  }
}

#pragma mark - allowedMovementForValidGesture Tests

- (void)testAllowedMovementForValidGesture_ReturnsExpectedThreshold
{
  // The allowed movement threshold defines the maximum distance (in points) a gesture
  // can move before it is no longer considered a valid tap/click. This value is used
  // to distinguish intentional drags from accidental micro-movements during gestures.
  CGFloat threshold = allowedMovementForValidGesture();

  XCTAssertEqualWithAccuracy(threshold, 8.0, 0.001, @"Gesture movement threshold should be 8 points");
}

@end
