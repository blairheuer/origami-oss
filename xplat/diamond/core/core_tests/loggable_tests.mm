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

#include <list>
#include <map>
#include <sstream>
#include <unordered_map>
#include <vector>

#import <Foundation/Foundation.h>
#import <XCTest/XCTest.h>

#import <diamond/core/loggable.h>

using namespace diamond;

class one : public diamond::loggable {
 public:
  one(std::string s) : s_(s) {};
  std::string to_string() const override {
    return s_;
  };

 private:
  std::string s_;
};

class two : public diamond::loggable {
 public:
  two(int x, double y, std::string s, std::list<one> v)
      : x_(x), y_(y), s_(s), v_(v) {};

  std::string to_string() const override {
    std::stringstream ss;
    ss << "x:" << x_ << " y:" << y_ << " s:" << s_;
    ss << "\nv:" << v_;
    return ss.str();
  };

  DIdentifier identifier() const override {
    return 2;
  }

 private:
  int x_;
  double y_;
  std::string s_;
  std::list<one> v_;
};

class three : public diamond::loggable {
 public:
  three(std::map<int, one> m) : m_(m) {};

  std::string to_string() const override {
    std::stringstream ss;
    ss << "m:" << m_;
    return ss.str();
  };

  DIdentifier identifier() const override {
    return 3;
  }

 private:
  std::map<int, one> m_;
};

struct testStruct {
  int val;

  friend std::ostream& operator<<(std::ostream& os, const testStruct& t);
};

std::ostream& operator<<(std::ostream& os, const testStruct& t) {
  os << t.val;
  return os;
}

@interface LoggableTests : XCTestCase

@end

@implementation LoggableTests

- (void)testBasic {
  one a1 = one("uno");
  const std::string expected = "uno";
  XCTAssertTrue(a1.to_string() == expected);
}

- (void)testNestedStruct {
  one a1 = one("uno");
  one a2 = one("dos");
  two t1 = two(1, 2.3, "Hello world", {a1, a2});
  const std::string expected =
      "x:1 y:2.3 s:Hello world\nv:[\n\tuno,\n\tdos,\n]\n";
  XCTAssertTrue(t1.to_string() == expected);
}

- (void)testIdempotent {
  one a1 = one("uno");
  one a2 = one("dos");
  two t1 = two(1, 2.3, "Hello world", {a1, a2});
  std::string s1 = t1.to_string();
  std::string s2 = t1.to_string();
  XCTAssertTrue(s1 == s2);
}

- (void)testIdentifier {
  one a1 = one("uno");
  one a2 = one("dos");
  two t1 = two(1, 2.3, "Hello world", {a1, a2});
  XCTAssertTrue(t1.identifier() == 2);
}

- (void)testMap {
  one a1 = one("uno");
  one a2 = one("dos");
  one a3 = one("tres");
  three test = three({{1, a1}, {2, a2}, {3, a3}});
  const std::string expected = "m:{\n\t1:uno,\n\t2:dos,\n\t3:tres,\n}\n";
  XCTAssertTrue(test.to_string() == expected);
}

- (void)testUnorderedEmptyMap {
  // This also let us know the template and concept works well with different
  // map-like containers.
  const std::unordered_map<int, one> map = {};
  std::stringstream ss;
  ss << map;

  const std::string expected = "{}\n";
  XCTAssertTrue(ss.str() == expected);
}

- (void)testVectorWithNativeType {
  const std::vector<int> vec = {1, 2, 3};
  std::stringstream ss;
  ss << vec;

  const std::string expected = "[\n\t1,\n\t2,\n\t3,\n]\n";
  XCTAssertTrue(
      ss.str() == expected,
      "ss = (%s) and expected (%s)",
      ss.str().c_str(),
      expected.c_str());
}

- (void)testVectorWithStruct {
  const std::vector<testStruct> vec = {
      testStruct{1}, testStruct{2}, testStruct{3}};
  std::stringstream ss;
  ss << vec;

  const std::string expected = "[\n\t1,\n\t2,\n\t3,\n]\n";
  XCTAssertTrue(
      ss.str() == expected,
      "ss = (%s) and expected (%s)",
      ss.str().c_str(),
      expected.c_str());
}

@end
