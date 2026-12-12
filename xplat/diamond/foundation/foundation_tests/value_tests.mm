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

#import <limits>

#import <XCTest/XCTest.h>

#import <diamond/foundation/types.h>
#import <diamond/foundation/value.h>
#import <folly/container/F14Set.h>

using diamond::Range;
using diamond::engine::Bool;
using diamond::engine::Float;
using diamond::engine::FloatVec2;
using diamond::engine::FloatVec3;
using diamond::engine::FloatVec4;
using diamond::engine::ID;
using diamond::engine::IDInvalid;
using diamond::engine::Integer;
using diamond::engine::Path;
using diamond::engine::PathElement;
using diamond::engine::PathInstruction;
using diamond::engine::TextAttribute;
using diamond::engine::TextAttributes;
using diamond::engine::Type;
using diamond::engine::Unstructured;
using diamond::engine::Value;

struct ExpectedValues {
  Type type;

  Float opFloat;
  FloatVec2 opFloatVec2;
  FloatVec3 opFloatVec3;
  FloatVec4 opFloatVec4;
  Integer opInteger;
  Bool opBool;
  ID opID;
  Path opPath;
  std::string opString;
  Unstructured asUnstructured;
  TextAttributes opTextAttributes;

  bool asUnstructuredRequiresCopy = true;
};

@interface ValueBaseTests : XCTestCase

@end

@implementation ValueBaseTests

- (void)expect:(const ExpectedValues&)ex value:(const Value&)v {
  XCTAssertEqual(ex.type, v.type());

  XCTAssertEqual(ex.opFloat, Float(v));

  {
    auto vec2 = FloatVec2(v);
    XCTAssertEqual(ex.opFloatVec2.x, vec2.x);
    XCTAssertEqual(ex.opFloatVec2.y, vec2.y);
  }

  {
    auto vec3 = FloatVec3(v);
    XCTAssertEqual(ex.opFloatVec3.x, vec3.x);
    XCTAssertEqual(ex.opFloatVec3.y, vec3.y);
    XCTAssertEqual(ex.opFloatVec3.z, vec3.z);
  }

  {
    auto vec4 = FloatVec4(v);
    XCTAssertEqual(ex.opFloatVec4.x, vec4.x);
    XCTAssertEqual(ex.opFloatVec4.y, vec4.y);
    XCTAssertEqual(ex.opFloatVec4.z, vec4.z);
    XCTAssertEqual(ex.opFloatVec4.w, vec4.w);
  }

  XCTAssertEqual(ex.opInteger, Integer(v));
  XCTAssertEqual(ex.opBool, Bool(v));
  XCTAssertEqual(ex.opID, ID(v));
  XCTAssertEqual(ex.opPath.elements, Path(v).elements);
  XCTAssertEqual(ex.opString, std::string(v));
  XCTAssertEqual(ex.opTextAttributes, TextAttributes(v));

  const auto uu = v.asUnstructuredRefOrCopy();
  XCTAssertEqual(ex.asUnstructured, uu.unstructured);
  XCTAssertEqual(ex.asUnstructuredRequiresCopy, uu.hasCopy());
}

- (void)testNonzeroIntegerValue {
  Value v((Integer)42);
  ExpectedValues expectations = {
      .type = Type::INTEGER,
      .opFloat = 42,
      .opBool = true,
      .opFloatVec2 = {42, 42},
      .opFloatVec3 = {42, 42, 42},
      .opFloatVec4 = {42, 42, 42, 42},
      .opInteger = 42,
      .opID = 42,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "42",
      .asUnstructured = Unstructured((Integer)42)};
  [self expect:expectations value:v];
}

- (void)testZeroIntegerValue {
  Value v((Integer)0);
  ExpectedValues expectations = {
      .type = Type::INTEGER,
      .opString = "0",
      .asUnstructured = Unstructured((Integer)0)};
  [self expect:expectations value:v];
}

- (void)testNonzeroFloatValue {
  Value v((Float)23.5);
  ExpectedValues expectations = {
      .type = Type::FLOAT,
      .opFloat = 23.5,
      .opBool = true,
      .opFloatVec2 = {23.5, 23.5},
      .opFloatVec3 = {23.5, 23.5, 23.5},
      .opFloatVec4 = {23.5, 23.5, 23.5, 23.5},
      .opInteger = 23,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "23.5",
      .asUnstructured = Unstructured((Float)23.5)};
  [self expect:expectations value:v];
}

- (void)testZeroFloatValue {
  Value v((Float)0);
  ExpectedValues expectations = {
      .type = Type::FLOAT,
      .opString = "0",
      .asUnstructured = Unstructured((Float)0)};
  [self expect:expectations value:v];
}

- (void)testNegativeZeroFloatValue {
  Value v((Float)0);
  ExpectedValues expectations = {
      .type = Type::FLOAT,
      .opString = "0",
      .asUnstructured = Unstructured((Float)0)};
  [self expect:expectations value:v];
}

- (void)testFalseBoolValue {
  Value v((Bool) false);
  ExpectedValues expectations = {
      .type = Type::BOOLEAN,
      .opString = "0",
      .asUnstructured = Unstructured(false)};
  [self expect:expectations value:v];
}

- (void)testTrueBoolValue {
  Value v((Bool) true);
  ExpectedValues expectations = {
      .type = Type::BOOLEAN,
      .opFloat = 1,
      .opBool = true,
      .opFloatVec2 = {1, 1},
      .opFloatVec3 = {1, 1, 1},
      .opFloatVec4 = {1, 1, 1, 1},
      .opInteger = 1,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "1",
      .asUnstructured = Unstructured(true)};
  [self expect:expectations value:v];
}

- (void)testFloatVec2Value {
  Value v(FloatVec2({1.5, 2.5}));
  ExpectedValues expectations = {
      .type = Type::VEC2,
      .opFloat = 1.5,
      .opBool = true,
      .opFloatVec2 = {1.5, 2.5},
      .opFloatVec3 = {1.5, 2.5, 0},
      .opFloatVec4 = {1.5, 2.5, 0, 0},
      .opInteger = 1,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "1.5, 2.5",
      .asUnstructured = Unstructured(FloatVec2({1.5, 2.5}))};
  [self expect:expectations value:v];
}

- (void)testFloatVec3Value {
  Value v(FloatVec3({4.5, 5.5, 6.5}));
  ExpectedValues expectations = {
      .type = Type::VEC3,
      .opFloat = 4.5,
      .opBool = true,
      .opFloatVec2 = {4.5, 5.5},
      .opFloatVec3 = {4.5, 5.5, 6.5},
      .opFloatVec4 = {4.5, 5.5, 6.5, 0},
      .opInteger = 4,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "4.5, 5.5, 6.5",
      .asUnstructured = Unstructured(FloatVec3({4.5, 5.5, 6.5}))};
  [self expect:expectations value:v];
}

- (void)testFloatVec4Value {
  Value v(FloatVec4({8.5, 9.5, 10.5, 11.5}));
  ExpectedValues expectations = {
      .type = Type::VEC4,
      .opFloat = 8.5,
      .opBool = true,
      .opFloatVec2 = {8.5, 9.5},
      .opFloatVec3 = {8.5, 9.5, 10.5},
      .opFloatVec4 = {8.5, 9.5, 10.5, 11.5},
      .opInteger = 8,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "8.5, 9.5, 10.5, 11.5",
      .asUnstructured = Unstructured(FloatVec4({8.5, 9.5, 10.5, 11.5}))};
  [self expect:expectations value:v];
}

- (void)testOperatorBoolOnVectorsMeansNotZeroVector {
  {
    Value v(FloatVec2{0, 0});
    XCTAssertEqual(false, Bool(v));
  }

  {
    Value v(FloatVec2{0, 1});
    XCTAssertEqual(true, Bool(v));
  }

  {
    Value v(FloatVec3{0, 0, 0});
    XCTAssertEqual(false, Bool(v));
  }

  {
    Value v(FloatVec3{0, 1, 0});
    XCTAssertEqual(true, Bool(v));
  }

  {
    Value v(FloatVec3{0, 0, 1});
    XCTAssertEqual(true, Bool(v));
  }

  {
    Value v(FloatVec4{0, 0, 0, 0});
    XCTAssertEqual(false, Bool(v));
  }

  {
    Value v(FloatVec4{0, 1, 0, 0});
    XCTAssertEqual(true, Bool(v));
  }

  {
    Value v(FloatVec4{0, 0, 1, 0});
    XCTAssertEqual(true, Bool(v));
  }

  {
    Value v(FloatVec4{0, 0, 0, 1});
    XCTAssertEqual(true, Bool(v));
  }
};

- (void)testEmptyStringValue {
  Value v("");
  ExpectedValues expectations = {
      .type = Type::STRING,
      .opFloat = 0,
      .opBool = false,
      .opInteger = 0,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "",
      .asUnstructured = Unstructured("")};
  [self expect:expectations value:v];
}

- (void)testNumericStringValue {
  Value v("1234.5");
  ExpectedValues expectations = {
      .type = Type::STRING,
      .opFloat = 1234.5,
      .opBool = true,
      .opFloatVec2 = {1234.5, 1234.5},
      .opFloatVec3 = {1234.5, 1234.5, 1234.5},
      .opFloatVec4 = {1234.5, 1234.5, 1234.5, 1234.5},
      .opInteger = 1234,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "1234.5",
      .asUnstructured = Unstructured("1234.5")};
  [self expect:expectations value:v];
}

- (void)testIntegerUnstructuredValue {
  Value v(Unstructured(Integer(42)));
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 42,
      .opFloatVec2 = {42, 42},
      .opFloatVec3 = {42, 42, 42},
      .opFloatVec4 = {42, 42, 42, 42},
      .opBool = true,
      .opInteger = 42,
      .opID = 42,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "42",
      .asUnstructured = Unstructured((Integer)42),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testFloatUnstructuredValue {
  Value v(Unstructured(Float(23.5)));
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 23.5,
      .opBool = true,
      .opFloatVec2 = {23.5, 23.5},
      .opFloatVec3 = {23.5, 23.5, 23.5},
      .opFloatVec4 = {23.5, 23.5, 23.5, 23.5},
      .opInteger = 23,
      .opID = 23,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "23.5",
      .asUnstructured = Unstructured((Float)23.5),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testStringUnstructuredValue {
  Value v(Unstructured("hello"));
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 1.0,
      .opBool = true,
      .opInteger = 1,
      .opFloatVec2 = {1, 1},
      .opFloatVec3 = {1, 1, 1},
      .opFloatVec4 = {1, 1, 1, 1},
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "hello",
      .asUnstructured = Unstructured("hello"),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testUndefinedUnstructuredValue {
  Value v(Unstructured::empty());
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 0,
      .opBool = false,
      .opInteger = 0, // Yup, Bool(v) != Bool(Integer(v))
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "null",
      .asUnstructured = Unstructured::empty(),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testArrayUnstructuredValue {
  Unstructured::Array arr = {(Integer)1, "hello"};
  Value v = Unstructured(arr);
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 0,
      .opFloatVec2 = {1, 1},
      .opFloatVec3 = {1, 1, 0},
      .opFloatVec4 = {1, 1, 0, 0},
      .opBool = true,
      .opInteger = 0,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "[1,\"hello\"]",
      .asUnstructured = Unstructured(arr),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testMapUnstructuredValue {
  Unstructured::Map m = {
      {"hello", (Integer)1},
      {"goodbye", "world"},
  };
  Value v = Unstructured(m);
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 0,
      .opBool = true,
      .opInteger = 0,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "{\"goodbye\":\"world\",\"hello\":1}",
      .asUnstructured = Unstructured(m),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testIdUnstructuredValue {
  Value v = Unstructured(ID(1234));
  ExpectedValues expectations = {
      .type = Type::UNSTRUCTURED,
      .opFloat = 0,
      .opBool = true,
      .opInteger = 0,
      .opID = ID(1234),
      .opPath = *Path::empty(),
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "1234",
      .asUnstructured = Unstructured(ID(1234)),
      .asUnstructuredRequiresCopy = false,
  };
  [self expect:expectations value:v];
}

- (void)testNonemptyPathValue {
  Path p;
  p.elements.push_back(PathElement{PathInstruction::MoveTo, {{1, 2}}});
  Value v = Value(p);
  ExpectedValues expectations = {
      .type = Type::PATH,
      .opFloat = 1,
      .opBool = true,
      .opInteger = 1,
      .opID = IDInvalid,
      .opPath = p,
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "Path",
      .asUnstructured = p.asUnstructured()};
  [self expect:expectations value:v];
}

- (void)testEmptyPathValue {
  Path p;
  Value v = Value(p);
  ExpectedValues expectations = {
      .type = Type::PATH,
      .opFloat = 0,
      .opBool = false,
      .opInteger = 0,
      .opID = IDInvalid,
      .opPath = p,
      .opTextAttributes = *TextAttributes::empty(),
      .opString = "Empty Path",
      .asUnstructured = Unstructured::empty()};
  [self expect:expectations value:v];
}

- (void)testNonEmptyTextAttributesValue {
  TextAttributes t1{
      .length = 0,
  };

  TextAttribute starter = {
      .range = Range(0, 11),
  };
  // Should be empty at start.
  t1.pushAttribute(starter);

  Value v = Value(t1);
  ExpectedValues expectations = {
      .type = Type::TEXT_ATTRIBUTES,
      .opFloat = 1,
      .opBool = true,
      .opInteger = 1,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = t1,
      .opString = "Text Attributes",
      .asUnstructured = t1.asUnstructured()};
  [self expect:expectations value:v];
}

- (void)testEmptyTextAttributesValue {
  TextAttributes t1 = {
      .length = 0,
  };
  Value v = Value(t1);
  ExpectedValues expectations = {
      .type = Type::TEXT_ATTRIBUTES,
      .opFloat = 0,
      .opBool = false,
      .opInteger = 0,
      .opID = IDInvalid,
      .opPath = *Path::empty(),
      .opTextAttributes = t1,
      .opString = "Empty Text Attributes",
      .asUnstructured = Unstructured::empty()};
  [self expect:expectations value:v];
}

- (void)testIdValue {
  const std::vector<Type> types = {
      Type::IMAGE,
      Type::VIDEO,
      Type::SOUND,
      Type::DATAFILE,
      Type::SCRIPT,
      Type::KEYFRAMES,
      Type::SPARK_EFFECT,
      Type::LOTTIE_ANIMATION};
  for (auto type : types) {
    const Value v(ID(1234), type);
    ExpectedValues expectations = {
        .type = type,
        .opFloat = 1,
        .opBool = true,
        .opInteger = 1,
        .opID = 1234,
        .opPath = *Path::empty(),
        .opTextAttributes = *TextAttributes::empty(),
        .opString = "1234",
        .asUnstructured = Unstructured::Resource{type, 1234},
    };
    [self expect:expectations value:v];
  }
}

- (void)testAsType {
  // Value::asType should do the same as our expect() function here to convert,
  // so do a spot check to confirm that seems to be the case across all types.
  Value v(Float(1.0));

  // Prepare unstructured to set below.
  Value vAsUnstructuredType = v.asType(Type::UNSTRUCTURED);
  const auto uu = vAsUnstructuredType.asUnstructuredRefOrCopy();

  ExpectedValues expectations = {
      .type = Type::FLOAT,
      .opFloat = v.asType(Type::FLOAT),
      .opFloatVec2 = v.asType(Type::VEC2),
      .opFloatVec3 = v.asType(Type::VEC3),
      .opFloatVec4 = v.asType(Type::VEC4),
      .opBool = v.asType(Type::BOOLEAN),
      .opInteger = v.asType(Type::INTEGER),
      .opID = v.asType(Type::IMAGE),
      .opPath = v.asType(Type::PATH),
      .opTextAttributes = v.asType(Type::TEXT_ATTRIBUTES),
      .opString = v.asType(Type::STRING),
      .asUnstructured = uu.unstructured,
  };

  [self expect:expectations value:v];
}

- (void)testReferencedResourceIDs {
  const Integer notResourceID = 1000;
  const ID imageID = 1234;
  const ID videoID = 5678;

  {
    // Integer
    const Value v = Value(notResourceID);
    const auto rr = v.referencedResourceIDs();
    XCTAssertTrue(rr.empty());
  }

  {
    // Image
    const Value v = Value::Image(imageID);
    const auto rr = v.referencedResourceIDs();
    XCTAssertFalse(rr.empty());
    XCTAssertEqual(rr.size(), 1);
    XCTAssertTrue(rr.contains(imageID));
  }

  {
    // Unstructured Map without Resource Reference
    const Value v = Value(Unstructured::Map{});
    const auto rr = v.referencedResourceIDs();
    XCTAssertTrue(rr.empty());
  }

  {
    // Unstructured with direct ID
    const Value v = Value(Unstructured(imageID));
    const auto rr = v.referencedResourceIDs();
    XCTAssertFalse(rr.empty());
    XCTAssertEqual(rr.size(), 1);
    XCTAssertTrue(rr.contains(imageID));
  }

  {
    // Unstructured Map with 1 Resource Reference
    const Value v = Value(
        Unstructured::Map{
            {"image", Value::Resource{Type::IMAGE, imageID}},
            {"not", notResourceID},
        });
    const auto rr = v.referencedResourceIDs();
    XCTAssertFalse(rr.empty());
    XCTAssertEqual(rr.size(), 1);
    XCTAssertTrue(rr.contains(imageID));
  }

  {
    // Unstructured Map with 2 Resource References
    const Value v = Value(
        Unstructured::Map{
            {"image", Value::Resource{Type::IMAGE, imageID}},
            {"video", Value::Resource{Type::VIDEO, videoID}},
            {"not", notResourceID},
        });
    const auto rr = v.referencedResourceIDs();
    XCTAssertFalse(rr.empty());
    XCTAssertEqual(rr.size(), 2);
    XCTAssertTrue(rr.contains(imageID));
    XCTAssertTrue(rr.contains(videoID));
  }

  {
    // Unstructured with deeply nested Resource Reference
    const Value v = Value(
        Unstructured::Array{
            Unstructured::Map{
                {"images",
                 Unstructured::Array{
                     Value::Resource{Type::IMAGE, imageID},
                 }},
                {"not", notResourceID},
            },
        });
    const auto rr = v.referencedResourceIDs();
    XCTAssertFalse(rr.empty());
    XCTAssertEqual(rr.size(), 1);
    XCTAssertTrue(rr.contains(imageID));
  }
}

@end
