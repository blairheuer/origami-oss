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

#import <diamond/foundation/dmath.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/value.h>

using namespace diamond::engine;

@interface DMathTests : XCTestCase

@end

@implementation DMathTests

- (void)testRelationalOperatorsPolicyAll {
  const Float v = 3.14159;
  const Float f = v;

  XCTAssertFalse(lt(v, f, RelationalOpsPolicy::ALL));
  XCTAssertTrue(le(v, f)); // Using default policy.
  XCTAssertTrue(ge(v + 1., f)); // Using default policy.

  const FloatVec2 aV2 = {1.0, 2.0};
  const FloatVec2 bV2 = {4.0, 1.0};
  XCTAssertFalse(lt(aV2, bV2)); // Using default policy.
  XCTAssertFalse(gt(aV2, bV2, RelationalOpsPolicy::ALL));

  const FloatVec3 aV3 = {4.0, 6.0, 6.0};
  const FloatVec3 bV3 = {7.0, 8.0, 6.1};
  XCTAssertFalse(lt(aV3, v)); // Using default policy.
  XCTAssertTrue(ge(aV3, f, RelationalOpsPolicy::ALL));
  XCTAssertTrue(gt(bV3, aV3)); // Using default policy.

  const FloatVec4 aV4 = {.0};
  const FloatVec4 bV4 = {1, 1, 1, 0.};
  XCTAssertFalse(gt(aV4, v, RelationalOpsPolicy::ALL));
  XCTAssertTrue(le(aV4, v, RelationalOpsPolicy::ALL));
  XCTAssertTrue(ge(bV4, aV4, RelationalOpsPolicy::ALL));
}

- (void)testRelationalOperatorsPolicyAny {
  const Float v = 3.14159;
  const Float f = v;

  XCTAssertFalse(lt(v, f, RelationalOpsPolicy::ANY));
  XCTAssertTrue(le(v, f, RelationalOpsPolicy::ANY));
  XCTAssertTrue(ge(v + 1., f, RelationalOpsPolicy::ANY));

  const FloatVec2 aV2 = {1.0, 2.0};
  const FloatVec2 bV2 = {4.0, 1.0};
  XCTAssertTrue(lt(aV2, bV2, RelationalOpsPolicy::ANY));
  XCTAssertTrue(gt(aV2, bV2, RelationalOpsPolicy::ANY));

  const FloatVec3 aV3 = {3.0, 6.0, 6.0};
  const FloatVec3 bV3 = {7.0, 8.0, 6.1};
  XCTAssertTrue(lt(aV3, v, RelationalOpsPolicy::ANY));
  XCTAssertTrue(ge(aV3, f, RelationalOpsPolicy::ANY));
  XCTAssertTrue(gt(bV3, aV3, RelationalOpsPolicy::ANY));

  const FloatVec4 aV4 = {.0};
  const FloatVec4 bV4 = {1, 1, 1, 0.};
  XCTAssertFalse(gt(aV4, v, RelationalOpsPolicy::ANY));
  XCTAssertTrue(le(aV4, v, RelationalOpsPolicy::ANY));
  XCTAssertTrue(ge(bV4, aV4, RelationalOpsPolicy::ANY));
}

- (void)testRelationalOperatorsPolicyMost {
  const Float v = 3.14159;
  const Float f = v;

  XCTAssertFalse(lt(v, f, RelationalOpsPolicy::MOST));
  XCTAssertTrue(le(v, f, RelationalOpsPolicy::MOST));
  XCTAssertTrue(ge(v + 1., f, RelationalOpsPolicy::MOST));

  const FloatVec2 aV2 = {1.0, 2.0};
  const FloatVec2 bV2 = {4.0, 1.0};
  XCTAssertFalse(lt(aV2, bV2, RelationalOpsPolicy::MOST));
  XCTAssertFalse(gt(aV2, bV2, RelationalOpsPolicy::MOST));

  const FloatVec3 aV3 = {3.0, 6.0, 6.0};
  const FloatVec3 bV3 = {7.0, 8.0, 6.1};
  const FloatVec3 cV3 = {7.0, 4.0, 5.0};
  XCTAssertFalse(lt(aV3, v, RelationalOpsPolicy::MOST));
  XCTAssertTrue(ge(aV3, f, RelationalOpsPolicy::MOST));
  XCTAssertTrue(gt(bV3, aV3, RelationalOpsPolicy::MOST));
  XCTAssertTrue(lt(cV3, aV3, RelationalOpsPolicy::MOST));

  const FloatVec4 aV4 = {.0};
  const FloatVec4 bV4 = {1, 1, 1, 0.};
  const FloatVec4 cV4 = {2, 2, 1, 0.};
  XCTAssertFalse(gt(aV4, v, RelationalOpsPolicy::MOST));
  XCTAssertTrue(le(aV4, v, RelationalOpsPolicy::MOST));
  XCTAssertTrue(ge(bV4, aV4, RelationalOpsPolicy::MOST));
  XCTAssertTrue(gt(bV4, aV4, RelationalOpsPolicy::MOST));
  XCTAssertFalse(gt(cV4, bV4, RelationalOpsPolicy::MOST));
}

@end
