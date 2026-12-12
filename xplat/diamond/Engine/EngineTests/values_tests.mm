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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/path_builder.h>
#include <diamond/foundation/text_attributes.h>

using namespace diamond;
using namespace diamond::engine;

@interface ValueTests : XCTestCase

@end

@implementation ValueTests

- (void)testIntIsInt {
  Value intValue = Value(7);
  XCTAssertEqual(7, Integer(intValue));
}

- (void)testIntCastToFloatMatch {
  Value intValue = Value(7);
  XCTAssertEqual(7.0, Float(intValue));
}

- (void)testIntCastToBoolTrueMatch {
  Value intValue = Value(7);
  XCTAssertEqual(true, Bool(intValue));
}

- (void)testFloatIsFloat {
  Value floatValue = Value(7.0);
  XCTAssertEqual(7.0, Float(floatValue));
}

- (void)testFloatCastToIntMatch {
  Value floatValue = Value(7.0);
  XCTAssertEqual(7, Integer(floatValue));
}

- (void)testFloatCastToIntWithEpsilon {
  Value floatValueUnder1K = Value(2.999995);
  XCTAssertEqual(3, Integer(floatValueUnder1K));
  XCTAssertTrue("3" == to_string(Value(floatValueUnder1K)));

  Value floatValueUnderEpsilon = Value(2.99999);
  XCTAssertEqual(2, Integer(floatValueUnderEpsilon));
  XCTAssertTrue("2.99999" == to_string(Value(floatValueUnderEpsilon)));

  Value floatValueOver1K = Value(1000.99995);
  XCTAssertEqual(1001, Integer(floatValueOver1K));
  XCTAssertTrue("1001" == to_string(Value(floatValueOver1K)));

  Value floatValue1K = Value(1000.9999);
  XCTAssertEqual(1000, Integer(floatValue1K));
  XCTAssertTrue("1000.9999" == to_string(Value(floatValue1K)));
}

- (void)testFloatCastToBoolTrueMatch {
  Value floatValue = Value(7.0);
  XCTAssertEqual(true, Bool(floatValue));
}

- (void)testTrueBoolIsBool {
  Value boolValue = Value(true);
  XCTAssertEqual(true, Bool(boolValue));
}

- (void)testFalseBoolIsBool {
  Value boolValue = Value(false);
  XCTAssertEqual(false, Bool(boolValue));
}

- (void)testTrueBoolCastToIntMatch {
  Value boolValue = Value(true);
  XCTAssertEqual(1, Integer(boolValue));
}

- (void)testFalseBoolCastToIntMatch {
  Value boolValue = Value(false);
  XCTAssertEqual(0, Integer(boolValue));
}

- (void)testTrueBoolCastToFloatMatch {
  Value boolValue = Value(true);
  XCTAssertEqual(1.0, Float(boolValue));
}

- (void)testUpcastFloatToVectors {
  Value floatValue = Value(1.23);
  XCTAssertEqual(FloatVec2(floatValue).x, ((FloatVec2){1.23, 1.23}).x);
  XCTAssertEqual(FloatVec2(floatValue).y, ((FloatVec2){1.23, 1.23}).y);

  XCTAssertEqual(FloatVec3(floatValue).x, ((FloatVec3){1.23, 1.23, 1.23}).x);
  XCTAssertEqual(FloatVec3(floatValue).y, ((FloatVec3){1.23, 1.23, 1.23}).y);
  XCTAssertEqual(FloatVec3(floatValue).z, ((FloatVec3){1.23, 1.23, 1.23}).z);

  XCTAssertEqual(
      FloatVec4(floatValue).x, ((FloatVec4){1.23, 1.23, 1.23, 1.23}).x);
  XCTAssertEqual(
      FloatVec4(floatValue).y, ((FloatVec4){1.23, 1.23, 1.23, 1.23}).y);
  XCTAssertEqual(
      FloatVec4(floatValue).z, ((FloatVec4){1.23, 1.23, 1.23, 1.23}).z);
  XCTAssertEqual(
      FloatVec4(floatValue).w, ((FloatVec4){1.23, 1.23, 1.23, 1.23}).w);
}

- (void)testUpcastIntToVectors {
  Value intValue = Value(1);
  XCTAssertEqual(FloatVec2(intValue).x, ((FloatVec2){1.0, 1.0}).x);
  XCTAssertEqual(FloatVec2(intValue).y, ((FloatVec2){1.0, 1.0}).y);

  XCTAssertEqual(FloatVec3(intValue).x, ((FloatVec3){1.0, 1.0, 1.0}).x);
  XCTAssertEqual(FloatVec3(intValue).y, ((FloatVec3){1.0, 1.0, 1.0}).y);
  XCTAssertEqual(FloatVec3(intValue).z, ((FloatVec3){1.0, 1.0, 1.0}).z);

  XCTAssertEqual(FloatVec4(intValue).x, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).x);
  XCTAssertEqual(FloatVec4(intValue).y, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).y);
  XCTAssertEqual(FloatVec4(intValue).z, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).z);
  XCTAssertEqual(FloatVec4(intValue).w, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).w);
}

- (void)testUpcastBoolToVectors {
  Value trueValue = Value(true);
  XCTAssertEqual(FloatVec2(trueValue).x, ((FloatVec2){1.0, 1.0}).x);
  XCTAssertEqual(FloatVec2(trueValue).y, ((FloatVec2){1.0, 1.0}).y);

  XCTAssertEqual(FloatVec3(trueValue).x, ((FloatVec3){1.0, 1.0, 1.0}).x);
  XCTAssertEqual(FloatVec3(trueValue).y, ((FloatVec3){1.0, 1.0, 1.0}).y);
  XCTAssertEqual(FloatVec3(trueValue).z, ((FloatVec3){1.0, 1.0, 1.0}).z);

  XCTAssertEqual(FloatVec4(trueValue).x, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).x);
  XCTAssertEqual(FloatVec4(trueValue).y, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).y);
  XCTAssertEqual(FloatVec4(trueValue).z, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).z);
  XCTAssertEqual(FloatVec4(trueValue).w, ((FloatVec4){1.0, 1.0, 1.0, 1.0}).w);

  Value falseValue = Value(false);
  XCTAssertEqual(FloatVec2(falseValue).x, ((FloatVec2){0.0, 0.0}).x);
  XCTAssertEqual(FloatVec2(falseValue).y, ((FloatVec2){0.0, 0.0}).y);

  XCTAssertEqual(FloatVec3(falseValue).x, ((FloatVec3){0.0, 0.0, 0.0}).x);
  XCTAssertEqual(FloatVec3(falseValue).y, ((FloatVec3){0.0, 0.0, 0.0}).y);
  XCTAssertEqual(FloatVec3(falseValue).z, ((FloatVec3){0.0, 0.0, 0.0}).z);

  XCTAssertEqual(FloatVec4(falseValue).x, ((FloatVec4){0.0, 0.0, 0.0, 0.0}).x);
  XCTAssertEqual(FloatVec4(falseValue).y, ((FloatVec4){0.0, 0.0, 0.0, 0.0}).y);
  XCTAssertEqual(FloatVec4(falseValue).z, ((FloatVec4){0.0, 0.0, 0.0, 0.0}).z);
  XCTAssertEqual(FloatVec4(falseValue).w, ((FloatVec4){0.0, 0.0, 0.0, 0.0}).w);
}

- (void)testDowncastVectors {
  Value vec2Value((FloatVec2){1.23, 4.56});
  XCTAssertEqual(Float(vec2Value), 1.23);
  XCTAssertEqual(Integer(vec2Value), 1);
  XCTAssertEqual(Bool(vec2Value), true);

  Value vec3Value((FloatVec3){1.23, 4.56, 5.67});
  XCTAssertEqual(Float(vec3Value), 1.23);
  XCTAssertEqual(Integer(vec3Value), 1);
  XCTAssertEqual(Bool(vec3Value), true);

  Value vec4Value((FloatVec4){1.23, 4.56, 5.67, 8.90});
  XCTAssertEqual(Float(vec4Value), 1.23);
  XCTAssertEqual(Integer(vec4Value), 1);
  XCTAssertEqual(Bool(vec4Value), true);
}

- (void)testImageConversions {
  Value opaqueValue = Value::Image(1234);
  Value opaqueInvalidValue = Value::Image(IDInvalid);

  // Allow opaques to be converted into Bool/Int/Float ~ is nil
  XCTAssertEqual(Value(1.0), Value((Float)opaqueValue));
  XCTAssertEqual(Value(1), Value((Integer)opaqueValue));
  XCTAssertEqual(Value(true), Value((Bool)opaqueValue));
  XCTAssertEqual((ID)1234, (ID)opaqueValue);

  XCTAssertEqual(Value(0.0), Value((Float)opaqueInvalidValue));
  XCTAssertEqual(Value(0), Value((Integer)opaqueInvalidValue));
  XCTAssertEqual(Value(false), Value((Bool)opaqueInvalidValue));
  XCTAssertEqual(IDInvalid, (ID)opaqueInvalidValue);

  // These types don't really make sense with that conversion
  XCTAssertEqual(
      Value::defaultValue(Type::VEC2), Value((FloatVec2)opaqueValue));
  XCTAssertEqual(
      Value::defaultValue(Type::VEC3), Value((FloatVec3)opaqueValue));
  XCTAssertEqual(
      Value::defaultValue(Type::VEC4), Value((FloatVec4)opaqueValue));
}

- (void)testVideoConversions {
  Value opaqueValue = Value::Video(1234);
  Value opaqueInvalidValue = Value::Video(IDInvalid);

  // Allow opaques to be converted into Bool/Int/Float ~ is nil
  XCTAssertEqual(Value(1.0), Value((Float)opaqueValue));
  XCTAssertEqual(Value(1), Value((Integer)opaqueValue));
  XCTAssertEqual(Value(true), Value((Bool)opaqueValue));
  XCTAssertEqual((ID)1234, (ID)opaqueValue);

  XCTAssertEqual(Value(0.0), Value((Float)opaqueInvalidValue));
  XCTAssertEqual(Value(0), Value((Integer)opaqueInvalidValue));
  XCTAssertEqual(Value(false), Value((Bool)opaqueInvalidValue));
  XCTAssertEqual(IDInvalid, (ID)opaqueInvalidValue);

  // These types don't really make sense with that conversion
  XCTAssertEqual(
      Value::defaultValue(Type::VEC2), Value((FloatVec2)opaqueValue));
  XCTAssertEqual(
      Value::defaultValue(Type::VEC3), Value((FloatVec3)opaqueValue));
  XCTAssertEqual(
      Value::defaultValue(Type::VEC4), Value((FloatVec4)opaqueValue));
}

- (void)testPathConversions {
  Path path = PathBuilder()
                  .moveTo(FloatVec2{0, 0})
                  .lineTo(FloatVec2{1, 0})
                  .close()
                  .build();

  Value pathValue = Value(path);
  Value emptyPathValue = Value(Path::empty());

  // Allow Paths to be converted into Bool/Int/Float ~ is nil/empty
  XCTAssertEqual(Value(1.0), Value((Float)pathValue));
  XCTAssertEqual(Value(1), Value((Integer)pathValue));
  XCTAssertEqual(Value(true), Value((Bool)pathValue));
  XCTAssertEqual(0, (ID)pathValue);

  XCTAssertEqual(Value(0.0), Value((Float)emptyPathValue));
  XCTAssertEqual(Value(0), Value((Integer)emptyPathValue));
  XCTAssertEqual(Value(false), Value((Bool)emptyPathValue));
  XCTAssertEqual(IDInvalid, (ID)emptyPathValue);

  // These types don't really make sense with that conversion
  XCTAssertEqual(Value::defaultValue(Type::VEC2), Value((FloatVec2)pathValue));
  XCTAssertEqual(Value::defaultValue(Type::VEC3), Value((FloatVec3)pathValue));
  XCTAssertEqual(Value::defaultValue(Type::VEC4), Value((FloatVec4)pathValue));
}

- (void)testTextAttributesConversions {
  TextAttribute sampleAtt1 = {
      .range = Range(0, 2),
      .fontName = "1",
  };

  TextAttributes textAttribs = {
      .length = 2,
      .attributes = {sampleAtt1},
  };

  Value textAttribValue = Value(textAttribs);
  Value emptyTextAttribValue = Value(TextAttributes::empty());

  // Allow Text Attributes to be converted into Bool/Int/Float ~ is nil/empty
  XCTAssertEqual(Value(1.0), Value((Float)textAttribValue));
  XCTAssertEqual(Value(1), Value((Integer)textAttribValue));
  XCTAssertEqual(Value(true), Value((Bool)textAttribValue));
  XCTAssertEqual(0, (ID)textAttribValue);

  XCTAssertEqual(Value(0.0), Value((Float)emptyTextAttribValue));
  XCTAssertEqual(Value(0), Value((Integer)emptyTextAttribValue));
  XCTAssertEqual(Value(false), Value((Bool)emptyTextAttribValue));
  XCTAssertEqual(IDInvalid, (ID)emptyTextAttribValue);
}

- (void)testIDInconvertibleTo {
  Value vec2Value((FloatVec2){1.0});
  Value vec3Value((FloatVec3){2.0});
  Value vec4Value((FloatVec4){3.0});

  XCTAssertEqual(IDInvalid, ID(vec2Value));
  XCTAssertEqual(IDInvalid, ID(vec3Value));
  XCTAssertEqual(IDInvalid, ID(vec4Value));
}

- (void)testCrosscastVectors {
  Value vec2Value((FloatVec2){1.0, 2.0});
  Value vec3Value((FloatVec3){2.0, 3.0, 4.0});
  Value vec4Value((FloatVec4){3.0, 4.0, 5.0, 6.0});

  XCTAssertEqual(
      Value((FloatVec3)vec2Value), Value((FloatVec3){1.0, 2.0, 0.0}));
  XCTAssertEqual(
      Value((FloatVec4)vec2Value), Value((FloatVec4){1.0, 2.0, 0.0, 0.0}));

  XCTAssertEqual(Value((FloatVec2)vec3Value), Value((FloatVec2){2.0, 3.0}));
  XCTAssertEqual(
      Value((FloatVec4)vec3Value), Value((FloatVec4){2.0, 3.0, 4.0, 0.0}));

  XCTAssertEqual(Value((FloatVec2)vec4Value), Value((FloatVec2){3.0, 4.0}));
  XCTAssertEqual(
      Value((FloatVec3)vec4Value), Value((FloatVec3){3.0, 4.0, 5.0}));
}

- (void)testTestEqualsSameType {
  XCTAssertEqual(true, Value(1.23) == Value(1.23));
  XCTAssertEqual(true, Value(1) == Value(1));
  XCTAssertEqual(true, Value::Image((ID)123) == Value::Image((ID)123));

  XCTAssertEqual(
      true,
      Value(PathBuilder().moveTo({0, 0}).lineTo({10, 10}).build()) ==
          Value(PathBuilder().moveTo({0, 0}).lineTo({10, 10}).build()));

  TextAttribute sampleAtt1 = {
      .range = Range(0, 2),
      .fontName = "1",
  };

  XCTAssertEqual(
      true,
      Value((TextAttributes){
          .length = 2,
          .attributes = {sampleAtt1},
      }) ==
          Value((TextAttributes){
              .length = 2,
              .attributes = {sampleAtt1},
          }));

  XCTAssertEqual(true, Value((FloatVec2){1, 2}) == Value((FloatVec2){1, 2}));
  XCTAssertEqual(
      true, Value((FloatVec3){1, 2, 3}) == Value((FloatVec3){1, 2, 3}));
  XCTAssertEqual(
      true, Value((FloatVec4){1, 2, 3, 4}) == Value((FloatVec4){1, 2, 3, 4}));
}

- (void)testTestNotEqualsSameType {
  XCTAssertEqual(false, Value(1.23) == Value(0.0));
  XCTAssertEqual(false, Value(1) == Value(99));
  XCTAssertEqual(false, Value::Image((ID)123) == Value::Image((ID)122));
  XCTAssertEqual(
      false,
      Value(PathBuilder().moveTo({0, 0}).lineTo({10, 10}).build()) ==
          Value(PathBuilder().moveTo({0, 0}).lineTo({20, 10}).build()));

  TextAttribute sampleAtt1 = {
      .range = Range(0, 2),
      .fontName = "1",
  };

  TextAttribute sampleAtt2 = {
      .range = Range(0, 2),
      .fontName = "3",
  };

  XCTAssertEqual(
      false,
      Value((TextAttributes){
          .length = 2,
          .attributes = {sampleAtt1},
      }) ==
          Value((TextAttributes){
              .length = 2,
              .attributes = {sampleAtt2},
          }));

  XCTAssertEqual(false, Value((FloatVec2){1, 2}) == Value((FloatVec2){}));
  XCTAssertEqual(false, Value((FloatVec3){1, 2, 3}) == Value((FloatVec3){}));
  XCTAssertEqual(false, Value((FloatVec4){1, 2, 3, 4}) == Value((FloatVec4){}));
}

- (void)testTestNotEqualsDifferentType {
  XCTAssertEqual(false, Value(1.23) == Value(123));
}

- (void)testDefaultValues {
  XCTAssertEqual(Value(0.0), Value::defaultValue(Type::FLOAT));
  XCTAssertEqual(Value((FloatVec2){}), Value::defaultValue(Type::VEC2));
  XCTAssertEqual(Value((FloatVec3){}), Value::defaultValue(Type::VEC3));
  XCTAssertEqual(Value((FloatVec4){}), Value::defaultValue(Type::VEC4));
  XCTAssertEqual(Value(0), Value::defaultValue(Type::INTEGER));
  XCTAssertEqual(Value::Image(IDInvalid), Value::defaultValue(Type::IMAGE));
  XCTAssertEqual(Value(Path::empty()), Value::defaultValue(Type::PATH));
  XCTAssertEqual(
      Value(TextAttributes::empty()),
      Value::defaultValue(Type::TEXT_ATTRIBUTES));
  XCTAssertEqual(Value(""), Value::defaultValue(Type::STRING));
  XCTAssertEqual(Value(false), Value::defaultValue(Type::BOOLEAN));
  XCTAssertEqual(
      Value(GradientColor({0.0, 0.0, 0.0, 1.0})),
      Value::defaultValue(Type::COLOR));
}

- (void)testDiamondTypeTemplate {
  XCTAssertEqual(Type::FLOAT, DiamondType<Float>());
  XCTAssertEqual(Type::VEC2, DiamondType<FloatVec2>());
  XCTAssertEqual(Type::VEC3, DiamondType<FloatVec3>());
  XCTAssertEqual(Type::VEC4, DiamondType<FloatVec4>());
  XCTAssertEqual(Type::BOOLEAN, DiamondType<Bool>());
  XCTAssertEqual(Type::INTEGER, DiamondType<Integer>());
}

- (void)testValueOpaqueTypes {
  XCTAssertEqual(Type::IMAGE, Value::Image(1234).type());
  XCTAssertEqual(Type::VIDEO, Value::Video(1235).type());
  XCTAssertEqual(Type::SOUND, Value::Sound(1236).type());
  XCTAssertEqual(Type::DATAFILE, Value::DataFile(1237).type());
  XCTAssertEqual(Type::SCRIPT, Value::Script(1238).type());

  XCTAssertNotEqual(Type::IMAGE, Value::Video(1235).type());
}

- (void)testRawDataToString {
  std::string s = "hello";
  Value rawValue = Value(RawData(folly::IOBuf::copyBuffer(s)));
  XCTAssertEqual("hello", to_string(rawValue));
}

- (void)testStringToRawData {
  const Value strValue = Value("hello");
  const RawData rawData = (RawData)strValue;
  XCTAssertEqual("hello", rawData.toString());
}

- (void)testRawDataAppendWithMove {
  RawData rawData1 = RawData(folly::IOBuf::fromString("Hello"));
  RawData rawData2 = RawData(folly::IOBuf::fromString(", "));
  RawData rawData3 = RawData(folly::IOBuf::fromString("World!"));

  rawData1.appendWithMove(std::move(rawData2));
  rawData1.appendWithMove(std::move(rawData3));
  XCTAssertEqual("Hello, World!", rawData1.toString());
}

- (void)testRawDataAddition {
  const RawData rawData1 = RawData(folly::IOBuf::fromString("Hello"));
  const RawData rawData2 = RawData(folly::IOBuf::fromString(", "));
  const RawData rawData3 = RawData(folly::IOBuf::fromString("World!"));

  const RawData result1 = rawData1 + rawData2 + rawData3;
  XCTAssertEqual("Hello, World!", result1.toString());

  // Test adding empty raw data.
  const RawData rawData4 = RawData();
  const RawData result2 = rawData1 + rawData2 + rawData3 + rawData4;
  XCTAssertEqual("Hello, World!", result2.toString());

  // Test adding to empty raw data.
  const RawData result3 = rawData4 + rawData1 + rawData2 + rawData3;
  XCTAssertEqual("Hello, World!", result3.toString());
}

- (void)testRawDataAddEquals {
  RawData rawData1 = RawData(folly::IOBuf::fromString("Hello"));
  const RawData rawData2 = RawData(folly::IOBuf::fromString(", "));
  const RawData rawData3 = RawData(folly::IOBuf::fromString("World!"));

  rawData1 += rawData2;
  rawData1 += rawData3;
  XCTAssertEqual("Hello, World!", rawData1.toString());

  // Test adding empty raw data.
  RawData rawData4 = RawData();
  rawData1 += rawData4;
  XCTAssertEqual("Hello, World!", rawData1.toString());

  // Test adding to empty raw data.
  rawData4 += rawData1;
  XCTAssertEqual("Hello, World!", rawData4.toString());
}

@end
