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

#import <Utils/DEDocumentActivityStats.h>

@interface DEDocumentActivityStatsTests : XCTestCase
@end

@implementation DEDocumentActivityStatsTests {
  DEDocumentActivityStats *_stats;
}

- (void)setUp
{
  [super setUp];
  _stats = [DEDocumentActivityStats new];
}

#pragma mark - onDocumentActivateWithInactiveTimeSpent

- (void)testActivate_WhenFirstActivation_SetsLastActiveTimeAndZeroInactiveTime
{
  NSTimeInterval inactiveTimeSpent = -1;
  NSTimeInterval before = [NSDate date].timeIntervalSince1970;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  NSTimeInterval after = [NSDate date].timeIntervalSince1970;

  XCTAssertNotNil(_stats.lastActiveTime, @"lastActiveTime should be set after activation");
  XCTAssertGreaterThanOrEqual(
    _stats.lastActiveTime.doubleValue, before, @"lastActiveTime should be >= time before call");
  XCTAssertLessThanOrEqual(_stats.lastActiveTime.doubleValue, after, @"lastActiveTime should be <= time after call");
  XCTAssertEqual(inactiveTimeSpent, 0, @"Inactive time should be 0 on first activation since lastInactiveTime is nil");
}

- (void)testActivate_WhenPreviouslyInactivated_InactiveTimeSpentIsNonNegative
{
  // First activate
  NSTimeInterval inactiveTimeSpent = 0;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  // Inactivate with nil idle time so lastInactiveTime = now
  NSTimeInterval activeTimeSpent = 0;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:nil];

  // Activate again - inactive time = now - lastInactiveTime >= 0
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  XCTAssertGreaterThanOrEqual(
    inactiveTimeSpent, 0, @"Inactive time should be non-negative after a previous inactivation");
}

#pragma mark - onDocumentInactivateWithActiveTimeSpent

- (void)testInactivate_WhenNoPriorActivation_ActiveTimeSpentIsZeroAndSetsInactiveTime
{
  NSTimeInterval activeTimeSpent = -1;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:nil];

  XCTAssertEqual(
    activeTimeSpent, 0, @"Active time should be 0 when there was no prior activation (DEReportMustFix path)");
  XCTAssertNotNil(_stats.lastInactiveTime, @"lastInactiveTime should be set even without prior activation");
}

- (void)testInactivate_AfterActivation_ActiveTimeMatchesTotalAccumulated
{
  NSTimeInterval inactiveTimeSpent = 0;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  // Use a controlled idle time 3 seconds after activation
  NSTimeInterval activationTime = _stats.lastActiveTime.doubleValue;
  NSNumber *idleTime = @(activationTime + 3.0);
  NSTimeInterval activeTimeSpent = 0;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime];

  XCTAssertEqualWithAccuracy(activeTimeSpent, 3.0, 0.01, @"Active time should be idleTime - activationTime = 3.0");
  XCTAssertEqualWithAccuracy(_stats.totalActiveTimeSpent,
                             activeTimeSpent,
                             0.001,
                             @"Total active time should equal the single session's active time");
}

- (void)testInactivate_WithLastInactiveTimeBeforeIdle_UsesProvidedTime
{
  NSTimeInterval inactiveTimeSpent = 0;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  NSNumber *idleTime = @(_stats.lastActiveTime.doubleValue + 1.0);
  NSTimeInterval activeTimeSpent = 0;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime];

  XCTAssertEqualObjects(_stats.lastInactiveTime, idleTime, @"lastInactiveTime should use the provided idle time");
}

- (void)testInactivate_WithNilLastInactiveTimeBeforeIdle_UsesCurrentTime
{
  NSTimeInterval inactiveTimeSpent = 0;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  NSTimeInterval before = [NSDate date].timeIntervalSince1970;
  NSTimeInterval activeTimeSpent = 0;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:nil];
  NSTimeInterval after = [NSDate date].timeIntervalSince1970;

  XCTAssertGreaterThanOrEqual(
    _stats.lastInactiveTime.doubleValue, before, @"lastInactiveTime should be >= time before call");
  XCTAssertLessThanOrEqual(
    _stats.lastInactiveTime.doubleValue, after, @"lastInactiveTime should be <= time after call");
}

#pragma mark - getTotalActiveTimeSpentUntilNow

- (void)testGetTotalActiveTimeSpentUntilNow_WhenNeverActivated_ReturnsZero
{
  NSTimeInterval total = [_stats getTotalActiveTimeSpentUntilNow];

  XCTAssertEqual(total, 0, @"Should return 0 when document was never activated (DEReportMustFix path)");
}

- (void)testGetTotalActiveTimeSpentUntilNow_WhenInactive_ReturnsExactAccumulatedTotal
{
  // Activate then inactivate with controlled time
  NSTimeInterval inactiveTimeSpent = 0;
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  NSNumber *idleTime = @(_stats.lastActiveTime.doubleValue + 5.0);
  NSTimeInterval activeTimeSpent = 0;
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime];

  NSTimeInterval total = [_stats getTotalActiveTimeSpentUntilNow];

  // When inactive (lastInactiveTime > lastActiveTime), should return exactly totalActiveTimeSpent
  XCTAssertEqualWithAccuracy(total, 5.0, 0.01, @"When inactive, should return accumulated total of 5.0 seconds");
  XCTAssertEqual(total,
                 _stats.totalActiveTimeSpent,
                 @"When inactive, getTotalActiveTimeSpentUntilNow should equal totalActiveTimeSpent");
}

#pragma mark - Multiple Activate/Inactivate Cycles

- (void)testMultipleCycles_TotalActiveTimeAccumulatesCorrectly
{
  NSTimeInterval inactiveTimeSpent = 0;
  NSTimeInterval activeTimeSpent = 0;

  // Cycle 1: 2-second active session
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  NSNumber *idleTime1 = @(_stats.lastActiveTime.doubleValue + 2.0);
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime1];
  XCTAssertEqualWithAccuracy(_stats.totalActiveTimeSpent, 2.0, 0.01, @"After cycle 1, total should be ~2.0s");

  // Cycle 2: 4-second active session
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  NSNumber *idleTime2 = @(_stats.lastActiveTime.doubleValue + 4.0);
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime2];
  XCTAssertEqualWithAccuracy(_stats.totalActiveTimeSpent, 6.0, 0.01, @"After cycle 2, total should be ~6.0s (2+4)");
}

- (void)testGetTotalActiveTimeSpentUntilNow_WhenReactivated_IncludesCurrentSessionTime
{
  NSTimeInterval inactiveTimeSpent = 0;
  NSTimeInterval activeTimeSpent = 0;

  // Cycle 1: activate then inactivate with controlled 3-second session
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  NSNumber *idleTime = @(_stats.lastActiveTime.doubleValue + 3.0);
  [_stats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:idleTime];
  NSTimeInterval accumulatedAfterCycle1 = _stats.totalActiveTimeSpent;

  XCTAssertEqualWithAccuracy(accumulatedAfterCycle1, 3.0, 0.01, @"After cycle 1, accumulated should be ~3.0s");

  // Reactivate (now active again)
  [_stats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];

  NSTimeInterval total = [_stats getTotalActiveTimeSpentUntilNow];

  // Should be >= accumulated total since it includes the ongoing session
  XCTAssertGreaterThanOrEqual(
    total, accumulatedAfterCycle1, @"When reactivated, total should include accumulated time plus ongoing session");
}

@end
