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

#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/foundation/array.h>

using namespace diamond::engine;

struct ExampleStruct {
  std::string foo;
};

struct CopyCounter {
  CopyCounter() : copyCount(0) {};
  CopyCounter(const CopyCounter& other) : copyCount(other.copyCount + 1) {
    NSLog(@"making copy");
  };
  CopyCounter(const CopyCounter&& other) : copyCount(other.copyCount) {};

  bool operator==(const CopyCounter& other) const {
    return other.copyCount == copyCount;
  }

  int copyCount;
};

@interface BaseTests : XCTestCase

@end

@implementation BaseTests

- (void)testArrayBasics {
  {
    auto p = Array<int>();
    XCTAssertEqual(0, p.size());
  }
  {
    auto p = Array<int>{};
    XCTAssertEqual(0, p.size());
  }
  {
    const auto p = Array<int>{};
    const auto q = p;
    XCTAssertEqual(0, q.size());
  }

  {
    auto p = Array<ExampleStruct>{ExampleStruct()};
    XCTAssertEqual("", p[0].foo);
  }

  {
    auto p =
        Array<ExampleStruct>{ExampleStruct{.foo = "123"}, {"456"}, {"7812"}};
    XCTAssertEqual("123", p[0].foo);
  }
}

- (void)testArrayDoesntCopy {
  Array<CopyCounter> p({CopyCounter(), CopyCounter()});
  std::vector<CopyCounter> q({CopyCounter(), CopyCounter()});

  // It seems that we have to copy once on making these, but once copied in, no
  // further copies should be made
  XCTAssertEqual(1, p[0].copyCount);
  XCTAssertEqual(1, p[1].copyCount);
  XCTAssertEqual(1, q[0].copyCount);
  XCTAssertEqual(1, q[1].copyCount);

  Array<CopyCounter> p0 = p;
  std::vector<CopyCounter> q0 = q;

  // This is also testing that grabbing an item out of the array doesn't copy it

  XCTAssertEqual(1, p0[0].copyCount);
  XCTAssertEqual(1, p0[1].copyCount);
  // std::vector will have copied the item
  XCTAssertEqual(2, q0[0].copyCount);
  XCTAssertEqual(2, q0[1].copyCount);

  Array<CopyCounter> testEq = p0;
  XCTAssertEqual(true, testEq == p0);
}

- (void)testArrayDoesntCopyMoveConstructor {
  Array<CopyCounter> a({CopyCounter()});
  Array<CopyCounter> b(Array<CopyCounter>{CopyCounter()});

  XCTAssertEqual(1, a[0].copyCount);
  XCTAssertEqual(1, b[0].copyCount);
}

- (void)testArrayConstructorFromVectorRefDoesntCopy {
  std::vector<CopyCounter> a{CopyCounter()};
  Array<CopyCounter> b(std::vector<CopyCounter>{CopyCounter()});

  XCTAssertEqual(1, a[0].copyCount);
  XCTAssertEqual(1, b[0].copyCount);
}

- (void)testArrayAssignFromVectorRefDoesntCopy {
  std::vector<CopyCounter> a{CopyCounter()};
  Array<CopyCounter> b = std::vector<CopyCounter>{CopyCounter()};

  XCTAssertEqual(1, a[0].copyCount);
  XCTAssertEqual(1, b[0].copyCount);
}

- (void)testArrayDoesntCopyInitializerList {
  // When making an initializer list from a literal c++ copies the members, thus
  // copyCount starts at 1 :/
  Array<CopyCounter> a = {CopyCounter()};
  XCTAssertEqual(1, a[0].copyCount);
}

- (void)testArrayMapDoesntCopyUnnecessarily {
  Array<CopyCounter> initial{CopyCounter(), CopyCounter(), CopyCounter()};
  auto byMakingNew = initial.map([](const CopyCounter& t) {
    // Return a new one
    return CopyCounter();
  });

  XCTAssertEqual(0, byMakingNew[0].copyCount);
  XCTAssertEqual(0, byMakingNew[1].copyCount);
  XCTAssertEqual(0, byMakingNew[2].copyCount);

  // We achive just no copies by using std::move() and being crazy.
  // The 1 copy number comes from the initial std::initializer_list copy
  auto byReturningSame = initial.map([](const CopyCounter& t) {
    // The std::move here lets us return by reference... yeah. ouch.
    return std::move(t);
  });
  XCTAssertEqual(1, byReturningSame[0].copyCount);
  XCTAssertEqual(1, byReturningSame[1].copyCount);
  XCTAssertEqual(1, byReturningSame[2].copyCount);
}

struct NoEqualsStruct {
  bool operator==(const NoEqualsStruct& other) const {
    return false;
  }
};

struct BasicStruct {
  int number;

  bool operator==(const BasicStruct& other) const {
    return number == other.number;
  }
};

- (void)testArrayEquality {
  Array<BasicStruct> first{{1}, {2}};
  Array<BasicStruct> second{{1}, {2}};

  // Should use deep equality here
  XCTAssertTrue(first == second);
}

- (void)testArrayEqualityOptimization {
  // Test that pointer equality optmization works
  Array<NoEqualsStruct> s = {NoEqualsStruct()};
  Array<NoEqualsStruct> q = s;

  XCTAssertEqual(true, s == q);
  XCTAssertEqual(false, s == Array<NoEqualsStruct>{NoEqualsStruct()});
}

@end
