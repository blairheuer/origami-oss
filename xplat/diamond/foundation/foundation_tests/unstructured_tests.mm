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

#import <utility>
#import <vector>

#import <XCTest/XCTest.h>

#import <diamond/foundation/defs.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/unstructured.h>
#import <diamond/foundation/value.h>

using diamond::engine::Float;
using diamond::engine::FloatVec4;
using diamond::engine::ID;
using diamond::engine::IDInvalid;
using diamond::engine::Integer;
using diamond::engine::Unstructured;
using diamond::engine::Value;

using namespace diamond::engine;

@interface UnstructuredTest : XCTestCase
@end

@implementation UnstructuredTest

- (void)testExpectUndefined {
  const Unstructured un = Unstructured::empty();
  XCTAssertEqual(Unstructured::Type::UNDEFINED, un.type());
  XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
  XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
  XCTAssertEqual(Unstructured::nullResource(), un.asResource());
  XCTAssertEqual(0, un.asInteger());
  XCTAssertEqual(false, un.asBool());
  XCTAssertEqual(IDInvalid, un.asId());
  XCTAssertEqual(0., un.asFloat());
  XCTAssertEqual("null", un.asString());
}

- (void)testExpectMap {
  {
    // Populated map
    const Unstructured un = Unstructured::Map{
        {"hello", Unstructured((Integer)1)},
        {"goodbye", Unstructured("world")},
    };
    XCTAssertEqual(Unstructured::Type::MAP, un.type());
    XCTAssertEqual(un, un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("{\"goodbye\":\"world\",\"hello\":1}", un.asString());
  }

  {
    // Empty map
    const Unstructured un = Unstructured::emptyMap();
    XCTAssertEqual(Unstructured::Type::MAP, un.type());
    XCTAssertEqual(un, un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("{}", un.asString());
  }
}

- (void)testExpectArray {
  {
    // Populated array
    const Unstructured un = Unstructured::Array{(Integer)1, "hello"};
    XCTAssertEqual(Unstructured::Type::ARRAY, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(un, un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("[1,\"hello\"]", un.asString());
  }

  {
    // Empty array
    const Unstructured un = Unstructured::emptyArray();
    XCTAssertEqual(Unstructured::Type::ARRAY, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(un, un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("[]", un.asString());
  }
}

- (void)testExpectResource {
  {
    // Populated resource
    const Unstructured un = Unstructured::Resource{Type::IMAGE, 987654321};
    XCTAssertEqual(Unstructured::Type::RESOURCE_REFERENCE, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(un, un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(987654321, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("", un.asString());
  }

  {
    // Null resource
    const Unstructured un = Unstructured::nullResource();
    XCTAssertEqual(Unstructured::Type::RESOURCE_REFERENCE, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(un, un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("", un.asString());
  }
}

- (void)testExpectFloat {
  {
    // Non-zero float
    const Unstructured un = Unstructured((Float)1.5);
    XCTAssertEqual(Unstructured::Type::FLOAT, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(1, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(1, un.asId());
    XCTAssertEqual(1.5, un.asFloat());
    XCTAssertEqual("1.5", un.asString());
  }

  {
    // Zero float
    const Unstructured un = Unstructured((Float)0.);
    XCTAssertEqual(Unstructured::Type::FLOAT, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("0", un.asString());
  }
}

- (void)testExpectInteger {
  {
    // Non-zero integer
    const Unstructured un = Unstructured((Integer)42);
    XCTAssertEqual(Unstructured::Type::INTEGER, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(42, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(42, un.asId());
    XCTAssertEqual(42, un.asFloat());
    XCTAssertEqual("42", un.asString());
  }

  {
    // Zero integer
    const Unstructured un = Unstructured((Integer)0);
    XCTAssertEqual(Unstructured::Type::INTEGER, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(0, un.asId());
    XCTAssertEqual(0, un.asFloat());
    XCTAssertEqual("0", un.asString());
  }
}

- (void)testExpectBoolean {
  {
    // True
    const Unstructured un = Unstructured(true);
    XCTAssertEqual(Unstructured::Type::BOOLEAN, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(1, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(0, un.asId());
    XCTAssertEqual(1., un.asFloat());
    XCTAssertEqual("true", un.asString());
  }

  {
    // False
    const Unstructured un = Unstructured(false);
    XCTAssertEqual(Unstructured::Type::BOOLEAN, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(0, un.asId());
    XCTAssertEqual(0, un.asFloat());
    XCTAssertEqual("false", un.asString());
  }
}

- (void)testExpectIdentifier {
  {
    // Non-zero identifier
    const Unstructured un = Unstructured((ID)23);
    XCTAssertEqual(Unstructured::Type::ID, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(23, un.asId());
    XCTAssertEqual(0, un.asFloat());
    XCTAssertEqual("23", un.asString());
  }

  {
    // Zero identifier
    const Unstructured un = Unstructured(IDInvalid);
    XCTAssertEqual(Unstructured::Type::ID, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0, un.asFloat());
    XCTAssertEqual("0", un.asString());
  }
}

- (void)testExpectString {
  {
    // Populated string
    const Unstructured un = Unstructured("1234");
    XCTAssertEqual(Unstructured::Type::STRING, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(1234, un.asInteger());
    XCTAssertEqual(true, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(1234., un.asFloat());
    XCTAssertEqual("1234", un.asString());
  }
  {
    // Empty string
    const Unstructured un = Unstructured("");
    XCTAssertEqual(Unstructured::Type::STRING, un.type());
    XCTAssertEqual(Unstructured::emptyMap(), un.asMap());
    XCTAssertEqual(Unstructured::emptyArray(), un.asArray());
    XCTAssertEqual(Unstructured::nullResource(), un.asResource());
    XCTAssertEqual(0, un.asInteger());
    XCTAssertEqual(false, un.asBool());
    XCTAssertEqual(IDInvalid, un.asId());
    XCTAssertEqual(0., un.asFloat());
    XCTAssertEqual("", un.asString());
  }
}

- (void)testCheckFloatVec4ToUnstructured {
  FloatVec4 vec4 = FloatVec4{1, 0, 0, 1};
  Value v = Value(vec4);
  const auto uu = v.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  XCTAssertEqual(u.type(), Unstructured::Type::MAP);
  Unstructured::Map map = u.asMap();
  XCTAssertEqual(map["X"], Float(1));
  XCTAssertEqual(map["Y"], Float(0));
  XCTAssertEqual(map["Z"], Float(0));
  XCTAssertEqual(map["W"], Float(1));
}

- (void)testCheckAsMap {
  Unstructured::Map m =
      Unstructured(Unstructured::Map{{"hello", Unstructured(true)}}).asMap();
  XCTAssertEqual(m["hello"], true);
}

- (void)testCheckMapAssignment {
  Unstructured::Map m;
  Unstructured::Array a{"123", "ABC"};
  m = Unstructured(Unstructured::Map{{"hello", a}}).asMap();
  auto mh = m["hello"];
  XCTAssertEqual(mh.asArray(), a);
}

- (void)testCheckDimensionVec2ToUnstructured {
  DimensionVec2 dimension = DimensionVec2Make({30, 25});
  Value v = Value(dimension);
  const auto uu = v.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  XCTAssertEqual(u.type(), Unstructured::Type::MAP);
  Unstructured::Map map = u.asMap();
  XCTAssertEqual(map["X"], Float(30));
  XCTAssertEqual(map["Y"], Float(25));
}

- (void)testCheckDimensionVec2WithGrowAutoToUnstructured {
  DimensionVec2 dimension = DimensionVec2(
      Dimension(DimensionType::AUTO, 0), Dimension(DimensionType::GROW, 100));
  Value v = Value(dimension);
  const auto uu = v.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  XCTAssertEqual(u.type(), Unstructured::Type::MAP);
  Unstructured::Map map = u.asMap();
  XCTAssertEqual(map["X"], Float(0));
  XCTAssertEqual(map["Y"], Float(0));
}

- (void)testCheckSpacingVec2ToUnstructured {
  SpacingVec2 spacing = SpacingVec2Make({60, 100});
  Value v = Value(spacing);
  const auto uu = v.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  XCTAssertEqual(u.type(), Unstructured::Type::MAP);
  Unstructured::Map map = u.asMap();
  XCTAssertEqual(map["X"], Float(60));
  XCTAssertEqual(map["Y"], Float(100));
}

- (void)testCheckSpacingVec2WithGrowAutoToUnstructured {
  SpacingVec2 spacing = SpacingVec2(
      Spacing(SpacingType::AROUND, 0), Spacing(SpacingType::BETWEEN, 100));
  Value v = Value(spacing);
  const auto uu = v.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  XCTAssertEqual(u.type(), Unstructured::Type::MAP);
  Unstructured::Map map = u.asMap();
  XCTAssertEqual(map["X"], Float(0));
  XCTAssertEqual(map["Y"], Float(0));
}

@end
