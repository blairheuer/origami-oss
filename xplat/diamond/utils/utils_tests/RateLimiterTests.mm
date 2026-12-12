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

#import <chrono>

#import <XCTest/XCTest.h>

#import <diamond/utils/RateLimiter.h>

@interface RateLimiterTests : XCTestCase
@end

@implementation RateLimiterTests

- (void)testRateLimits {
  auto rateLimiter = diamond::RateLimiter(2, std::chrono::seconds(1));
  XCTAssertTrue(rateLimiter.allowCall());
  XCTAssertTrue(rateLimiter.allowCall());
  XCTAssertFalse(rateLimiter.allowCall());

  // Wait 2 seconds (maybe a better way to do this).
  dispatch_semaphore_t sema = dispatch_semaphore_create(0);
  dispatch_semaphore_wait(
      sema, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));

  XCTAssertTrue(rateLimiter.allowCall());
  XCTAssertTrue(rateLimiter.allowCall());
  XCTAssertFalse(rateLimiter.allowCall());
}

@end
