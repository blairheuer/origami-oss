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

#include <string>
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/jscore/jsi_time_manager.h>
#include <hermes/hermes.h>

using namespace diamond::js;
using namespace facebook::jsi;
using namespace facebook::hermes;

@interface JSITimeManagerTests : XCTestCase

@end

@implementation JSITimeManagerTests {
  std::unique_ptr<HermesRuntime> _runtime;
  std::unique_ptr<JSTimeManager> _timeManager;
}

#pragma mark - Setup

- (void)setUp {
  _runtime = makeHermesRuntime();
  _timeManager = std::make_unique<JSTimeManager>();
  _timeManager->installOnRuntime(*_runtime);
}

- (void)tearDown {
  _timeManager.reset();
  _runtime.reset();
}

#pragma mark - Basic State Tests

- (void)testInitiallyHasNoPendingTimers {
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testTickReturnsNoTimersPendingWhenEmpty {
  bool hasPending = _timeManager->tick(*_runtime, 0.016);
  XCTAssertFalse(hasPending);
}

#pragma mark - setTimeout Tests

- (void)testSetTimeoutSchedulesTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout(function(){}, 100);"), "");

  XCTAssertTrue(_timeManager->hasPendingTimers());
}

- (void)testSetTimeoutReturnsTimerId {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout(function(){}, 100);"), "");

  XCTAssertTrue(result.isNumber());
  XCTAssertGreaterThan(result.asNumber(), 0);
}

- (void)testSetTimeoutFiresAfterDelay {
  // Create a global variable that the callback will modify
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var callbackFired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setTimeout(function(){ callbackFired = true; }, 100);"),
      "");

  // Tick with less than delay - should NOT fire
  _timeManager->tick(*_runtime, 0.050); // 50ms
  auto beforeFire =
      _runtime->global().getProperty(*_runtime, "callbackFired").getBool();
  XCTAssertFalse(beforeFire);

  // Tick with enough time to reach delay - should fire
  _timeManager->tick(*_runtime, 0.060); // +60ms = 110ms total
  auto afterFire =
      _runtime->global().getProperty(*_runtime, "callbackFired").getBool();
  XCTAssertTrue(afterFire);
}

- (void)testSetTimeoutRemovedAfterFiring {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout(function(){ }, 100);"), "");

  XCTAssertTrue(_timeManager->hasPendingTimers());

  // Fire the timer
  _timeManager->tick(*_runtime, 0.150);

  // Should no longer have pending timers
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetTimeoutWithZeroDelay {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setTimeout(function(){ fired = true; }, 0);"),
      "");

  // Should fire on first tick even with small delta
  _timeManager->tick(*_runtime, 0.001);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertTrue(fired);
}

- (void)testSetTimeoutWithExtraArguments {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var receivedArgs = [];"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setTimeout(function(a, b, c){ receivedArgs = [a, b, c]; }, 10, 1, "
          "'hello', true);"),
      "");

  _timeManager->tick(*_runtime, 0.020);

  auto arr = _runtime->global()
                 .getProperty(*_runtime, "receivedArgs")
                 .getObject(*_runtime);
  XCTAssertEqual(arr.getProperty(*_runtime, "0").asNumber(), 1);
  XCTAssertTrue(
      arr.getProperty(*_runtime, "1").getString(*_runtime).utf8(*_runtime) ==
      "hello");
  XCTAssertTrue(arr.getProperty(*_runtime, "2").getBool());
}

#pragma mark - setInterval Tests

- (void)testSetIntervalSchedulesTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setInterval(function(){}, 100);"), "");

  XCTAssertTrue(_timeManager->hasPendingTimers());
}

- (void)testSetIntervalReturnsTimerId {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setInterval(function(){}, 100);"), "");

  XCTAssertTrue(result.isNumber());
  XCTAssertGreaterThan(result.asNumber(), 0);
}

- (void)testSetIntervalFiresRepeatedly {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var callCount = 0;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setInterval(function(){ callCount++; }, 50);"),
      ""); // 50ms interval

  // First fire at 50ms
  _timeManager->tick(*_runtime, 0.060);
  auto count1 =
      _runtime->global().getProperty(*_runtime, "callCount").asNumber();
  XCTAssertEqual(count1, 1);

  // Second fire at 100ms
  _timeManager->tick(*_runtime, 0.060);
  auto count2 =
      _runtime->global().getProperty(*_runtime, "callCount").asNumber();
  XCTAssertEqual(count2, 2);

  // Third fire at 150ms
  _timeManager->tick(*_runtime, 0.060);
  auto count3 =
      _runtime->global().getProperty(*_runtime, "callCount").asNumber();
  XCTAssertEqual(count3, 3);
}

- (void)testSetIntervalStaysPendingAfterFiring {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setInterval(function(){ }, 50);"), "");

  // Fire the interval
  _timeManager->tick(*_runtime, 0.060);

  // Should still have pending timers (interval repeats)
  XCTAssertTrue(_timeManager->hasPendingTimers());
}

#pragma mark - clearTimeout Tests

- (void)testClearTimeoutCancelsTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var id = setTimeout(function(){ fired = true; }, 50); "
          "clearTimeout(id);"),
      "");

  XCTAssertFalse(_timeManager->hasPendingTimers());

  // Tick past delay - should not fire
  _timeManager->tick(*_runtime, 0.100);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertFalse(fired);
}

- (void)testClearTimeoutWithInvalidIdIsNoOp {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("clearTimeout(99999);"), "");
  // Should not throw or crash
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

#pragma mark - clearInterval Tests

- (void)testClearIntervalCancelsTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var count = 0;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var id = setInterval(function(){ count++; }, 50);"),
      "");

  // Fire once
  _timeManager->tick(*_runtime, 0.060);
  auto count1 = _runtime->global().getProperty(*_runtime, "count").asNumber();
  XCTAssertEqual(count1, 1);

  // Clear the interval
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("clearInterval(id);"), "");

  XCTAssertFalse(_timeManager->hasPendingTimers());

  // Tick more - should not fire again
  _timeManager->tick(*_runtime, 0.060);
  auto count2 = _runtime->global().getProperty(*_runtime, "count").asNumber();
  XCTAssertEqual(count2, 1); // Still 1, not incremented
}

- (void)testClearIntervalWithInvalidIdIsNoOp {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("clearInterval(99999);"), "");
  // Should not throw or crash
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

#pragma mark - cancelAll Tests

- (void)testCancelAllClearsAllTimers {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout(function(){}, 100); "
                                     "setTimeout(function(){}, 200); "
                                     "setInterval(function(){}, 50);"),
      "");

  XCTAssertTrue(_timeManager->hasPendingTimers());

  _timeManager->cancelAll();

  XCTAssertFalse(_timeManager->hasPendingTimers());
}

#pragma mark - Multiple Timers Tests

- (void)testMultipleTimersWithDifferentDelays {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var order = []; "
          "setTimeout(function(){ order.push(2); }, 100); "
          "setTimeout(function(){ order.push(1); }, 50); "
          "setTimeout(function(){ order.push(3); }, 150);"),
      "");

  // Tick 60ms - first timer (50ms delay) should fire
  _timeManager->tick(*_runtime, 0.060);
  auto arr1 =
      _runtime->global().getProperty(*_runtime, "order").getObject(*_runtime);
  XCTAssertEqual(arr1.getProperty(*_runtime, "length").asNumber(), 1);
  XCTAssertEqual(arr1.getProperty(*_runtime, "0").asNumber(), 1);

  // Tick another 60ms (total 120ms) - second timer (100ms) should fire
  _timeManager->tick(*_runtime, 0.060);
  auto arr2 =
      _runtime->global().getProperty(*_runtime, "order").getObject(*_runtime);
  XCTAssertEqual(arr2.getProperty(*_runtime, "length").asNumber(), 2);
  XCTAssertEqual(arr2.getProperty(*_runtime, "1").asNumber(), 2);

  // Tick another 60ms (total 180ms) - third timer (150ms) should fire
  _timeManager->tick(*_runtime, 0.060);
  auto arr3 =
      _runtime->global().getProperty(*_runtime, "order").getObject(*_runtime);
  XCTAssertEqual(arr3.getProperty(*_runtime, "length").asNumber(), 3);
  XCTAssertEqual(arr3.getProperty(*_runtime, "2").asNumber(), 3);
}

- (void)testTimerCanScheduleAnotherTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var firstFired = false; "
          "var secondFired = false; "
          "setTimeout(function(){ "
          "  firstFired = true; "
          "  setTimeout(function(){ secondFired = true; }, 50); "
          "}, 50);"),
      "");

  // First tick - fires first timer, schedules second
  _timeManager->tick(*_runtime, 0.060);
  XCTAssertTrue(
      _runtime->global().getProperty(*_runtime, "firstFired").getBool());
  XCTAssertFalse(
      _runtime->global().getProperty(*_runtime, "secondFired").getBool());
  XCTAssertTrue(_timeManager->hasPendingTimers()); // Second timer pending

  // Second tick - fires second timer
  _timeManager->tick(*_runtime, 0.060);
  XCTAssertTrue(
      _runtime->global().getProperty(*_runtime, "secondFired").getBool());
  XCTAssertFalse(_timeManager->hasPendingTimers()); // No more timers
}

- (void)testTimerCallbackCanClearOtherTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var timer1Fired = false; "
          "var timer2Fired = false; "
          "var id2 = setTimeout(function(){ timer2Fired = true; }, 100); "
          "setTimeout(function(){ "
          "  timer1Fired = true; "
          "  clearTimeout(id2); "
          "}, 50);"),
      "");

  // Fire first timer at 50ms, which clears the second
  _timeManager->tick(*_runtime, 0.060);
  XCTAssertTrue(
      _runtime->global().getProperty(*_runtime, "timer1Fired").getBool());
  XCTAssertFalse(
      _runtime->global().getProperty(*_runtime, "timer2Fired").getBool());

  // Tick past 100ms - second timer should NOT fire (was cleared)
  _timeManager->tick(*_runtime, 0.100);
  XCTAssertFalse(
      _runtime->global().getProperty(*_runtime, "timer2Fired").getBool());
}

#pragma mark - Edge Cases

- (void)testSetTimeoutWithNoCallback {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout();"), "");

  // Should return undefined when no callback provided
  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetTimeoutWithNonFunctionCallback {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout('not a function', 100);"), "");

  // Should return undefined when callback is not a function
  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetTimeoutWithNegativeDelay {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setTimeout(function(){ fired = true; }, -100);"),
      "");

  // Negative delay should be treated as 0
  _timeManager->tick(*_runtime, 0.001);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertTrue(fired);
}

- (void)testSetTimeoutWithMissingDelay {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setTimeout(function(){ fired = true; });"),
      "");

  // Missing delay should default to 0
  _timeManager->tick(*_runtime, 0.001);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertTrue(fired);
}

#pragma mark - setImmediate Tests

- (void)testSetImmediateSchedulesTimer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setImmediate(function(){});"), "");

  XCTAssertTrue(_timeManager->hasPendingTimers());
}

- (void)testSetImmediateReturnsId {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setImmediate(function(){});"), "");

  XCTAssertTrue(result.isNumber());
  XCTAssertGreaterThan(result.asNumber(), 0);
}

- (void)testSetImmediateFiresOnFirstTick {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setImmediate(function(){ fired = true; });"),
      "");

  // Should fire on first tick even with tiny delta
  _timeManager->tick(*_runtime, 0.001);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertTrue(fired);
}

- (void)testSetImmediateRemovedAfterFiring {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setImmediate(function(){});"), "");

  XCTAssertTrue(_timeManager->hasPendingTimers());

  _timeManager->tick(*_runtime, 0.001);

  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetImmediateDoesNotRepeat {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var callCount = 0;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setImmediate(function(){ callCount++; });"),
      "");

  _timeManager->tick(*_runtime, 0.001);
  _timeManager->tick(*_runtime, 0.001);
  _timeManager->tick(*_runtime, 0.001);

  auto count =
      _runtime->global().getProperty(*_runtime, "callCount").asNumber();
  XCTAssertEqual(count, 1);
}

- (void)testSetImmediateWithExtraArguments {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var receivedArgs = [];"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "setImmediate(function(a, b){ receivedArgs = [a, b]; }, 'hello', "
          "42);"),
      "");

  _timeManager->tick(*_runtime, 0.001);

  auto arr = _runtime->global()
                 .getProperty(*_runtime, "receivedArgs")
                 .getObject(*_runtime);
  XCTAssertTrue(
      arr.getProperty(*_runtime, "0").getString(*_runtime).utf8(*_runtime) ==
      "hello");
  XCTAssertEqual(arr.getProperty(*_runtime, "1").asNumber(), 42);
}

- (void)testSetImmediateWithNoCallback {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setImmediate();"), "");

  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetImmediateWithNonFunctionCallback {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setImmediate('not a function');"), "");

  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

#pragma mark - clearImmediate Tests

- (void)testClearImmediateCancelsBeforeFiring {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var fired = false;"), "");

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var id = setImmediate(function(){ fired = true; }); "
          "clearImmediate(id);"),
      "");

  XCTAssertFalse(_timeManager->hasPendingTimers());

  _timeManager->tick(*_runtime, 0.001);
  auto fired = _runtime->global().getProperty(*_runtime, "fired").getBool();
  XCTAssertFalse(fired);
}

- (void)testClearImmediateWithInvalidIdIsNoOp {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("clearImmediate(99999);"), "");

  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testCancelAllIncludesImmediateTimers {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("setTimeout(function(){}, 100); "
                                     "setInterval(function(){}, 50); "
                                     "setImmediate(function(){});"),
      "");

  XCTAssertTrue(_timeManager->hasPendingTimers());

  _timeManager->cancelAll();

  XCTAssertFalse(_timeManager->hasPendingTimers());
}

- (void)testSetImmediateCanScheduleAnotherImmediate {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var firstFired = false; "
          "var secondFired = false; "
          "setImmediate(function(){ "
          "  firstFired = true; "
          "  setImmediate(function(){ secondFired = true; }); "
          "});"),
      "");

  // First tick fires the first immediate, which schedules the second
  _timeManager->tick(*_runtime, 0.001);
  XCTAssertTrue(
      _runtime->global().getProperty(*_runtime, "firstFired").getBool());
  XCTAssertFalse(
      _runtime->global().getProperty(*_runtime, "secondFired").getBool());
  XCTAssertTrue(_timeManager->hasPendingTimers());

  // Second tick fires the nested immediate
  _timeManager->tick(*_runtime, 0.001);
  XCTAssertTrue(
      _runtime->global().getProperty(*_runtime, "secondFired").getBool());
  XCTAssertFalse(_timeManager->hasPendingTimers());
}

@end
