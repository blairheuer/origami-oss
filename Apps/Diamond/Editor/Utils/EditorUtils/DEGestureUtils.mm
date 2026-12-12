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

#import "DEGestureUtils.h"

#import <DEReportObjC/DEReportObjC.h>

NSString *DEGestureStateName(NSGestureRecognizerState state)
{
  switch (state) {
    case NSGestureRecognizerStatePossible:
      return @"Possible";
    case NSGestureRecognizerStateBegan:
      return @"Began";
    case NSGestureRecognizerStateChanged:
      return @"Changed";
    case NSGestureRecognizerStateEnded:
      return @"Ended";
    case NSGestureRecognizerStateCancelled:
      return @"Cancelled";
    case NSGestureRecognizerStateFailed:
      return @"Failed";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(NSGestureRecognizerState, state);
  }
};

CGFloat allowedMovementForValidGesture(void)
{
  // This could eventually be dynamic based on the type of input device
  // the user is using
  return 8;
}
