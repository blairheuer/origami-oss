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

#import "DEDocumentActivityStats.h"

#import <DEReportObjC/DEReportObjC.h>

@interface DEDocumentActivityStats ()
@end

@implementation DEDocumentActivityStats

- (void)onDocumentActivateWithInactiveTimeSpent:(NSTimeInterval *)inactiveTimeSpent
{
  const NSTimeInterval now = [NSDate date].timeIntervalSince1970;
  _lastActiveTime = @(now);

  if (_lastInactiveTime != nil) {
    *inactiveTimeSpent = now - _lastInactiveTime.doubleValue;
  } else {
    *inactiveTimeSpent = 0;
  }
}

- (void)onDocumentInactivateWithActiveTimeSpent:(NSTimeInterval *)activeTimeSpent
                     // lastInactiveTimeBeforeIdle should only be used for user being idle, use nil for other cases.
                     lastInactiveTimeBeforeIdle:(NSNumber *)lastInactiveTimeBeforeIdle
{
  const NSTimeInterval now = [NSDate date].timeIntervalSince1970;
  // When user just finished idle, lastInactiveTime(an earlier timestamp) is nonnil and we should use it instead.
  // Otherwise the time spent being idle will be counted as active time.
  _lastInactiveTime = lastInactiveTimeBeforeIdle ?: @(now);

  if (_lastActiveTime != nil) {
    *activeTimeSpent = _lastInactiveTime.doubleValue - _lastActiveTime.doubleValue;
    _totalActiveTimeSpent += *activeTimeSpent;
  } else {
    DEReportMustFix(@"Document must have a valid lastActiveTime before");
    *activeTimeSpent = 0;
  }
}

- (NSTimeInterval)getTotalActiveTimeSpentUntilNow
{
  if (_lastActiveTime == nil) {
    DEReportMustFix(@"Document must have a valid lastActiveTime before");
    return 0;
  }

  if (_lastInactiveTime != nil && _lastInactiveTime.doubleValue > _lastActiveTime.doubleValue) {
    // The document is currently inactive
    return _totalActiveTimeSpent;
  } else {
    // The document is still active
    const NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    return _totalActiveTimeSpent + now - _lastActiveTime.doubleValue;
  }
}

@end
