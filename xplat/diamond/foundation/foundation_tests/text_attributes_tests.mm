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

#import <diamond/foundation/text_attributes.h>
#import <diamond/foundation/text_attributes_generated.h>

using namespace diamond;
using namespace diamond::engine;

// Builds a sample variable-font value: { "name": "Nunito", "wght": 700, "wdth":
// 100 }.
static Unstructured _sampleFontValue() {
  Unstructured::Map fontValue;
  fontValue["name"] = Unstructured(std::string("Nunito"));
  fontValue["wght"] = Unstructured((Float)700.0);
  fontValue["wdth"] = Unstructured((Float)100.0);
  return Unstructured(fontValue);
}

@interface TextAttributeTests : XCTestCase

@end

@implementation TextAttributeTests

static const TextAttribute sampleAttStarter = {
    .range = Range(0, 11),
};

static const TextAttribute sampleAtt1 = {
    .range = Range(0, 2),
    .fontName = "1",
};

static const TextAttribute sampleAtt2 = {
    .range = Range(2, 3),
    .fontName = "2",
};

static const TextAttribute sampleAtt3 = {
    .range = Range(5, 3),
    .fontSize = 1.0,
};

static const TextAttribute sampleAtt4 = {
    .range = Range(8, 2),
    .fontSize = 1.0,
    .foregroundColor = GradientColor({1., 1., 1., 1.}),
};

static const TextAttribute sampleAtt5 = {
    .range = Range(10, 1),
    .fontName = "1",
};

static const TextAttributes sampleAttributes1 = {
    .length = 11,
    .attributes = {sampleAtt1, sampleAtt2, sampleAtt3, sampleAtt4, sampleAtt5},
};

static const TextAttributes sampleAttributesStarter = {
    .length = 11,
    .attributes = {sampleAttStarter},
};

- (void)testAttributeEquality {
  TextAttribute t1 = {
      .range = Range(0, 5),
      .fontName = "font",
      .fontSize = 16.0,
  };

  TextAttribute t2 = {
      .range = Range(0, 5),
      .fontName = "font",
      .fontSize = 16.0,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute t3 = t1;
  t3.range = Range(0, 10);

  TextAttribute t4 = {
      .range = Range(0, 5),
      .fontName = "font",
      .fontSize = 16.0,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  // t1 and t2 should be different on the fgColor.
  XCTAssertFalse(isAttributeEqual(t1, t2));
  XCTAssertFalse(t2 == t1);
  // t1 and t3 should be equal attributes although the ranges are different
  XCTAssertTrue(isAttributeEqual(t1, t3));
  // testing for equality here on t1==t3 should be false for that reason.
  XCTAssertFalse(t1 == t3);
  // t2 and t4 should be completely equal.
  XCTAssertEqual(t2, t4);
}

- (void)testRangeOfAttributes {
  TextAttributes t1 = sampleAttributes1;

  Range r1(0, 0);
  auto attRange1 = t1.attributesInRange(Range(2, 2), r1);
  // We need to get only one attribute. And should be the second one.
  XCTAssertEqual(attRange1.size(), 1);
  XCTAssertEqual(sampleAtt2, attRange1[0]);
  XCTAssertTrue(r1 == Range(1, 1));

  Range r2(0, 0);
  auto attRange2 = t1.attributesInRange(Range(2, 7), r2);
  // This will get att2, att3 and att4.
  XCTAssertEqual(attRange2.size(), 3);
  XCTAssertEqual(sampleAtt2, attRange2[0]);
  XCTAssertEqual(sampleAtt3, attRange2[1]);
  XCTAssertEqual(sampleAtt4, attRange2[2]);
  XCTAssertTrue(r2 == Range(1, 3));

  auto attRange3 = t1.attributesInRange(Range(12, 7));
  // Out of range should get an empty array.
  XCTAssertTrue(attRange3.empty());

  auto attRange4 = t1.attributesInRange(Range());
  // Empty range does not have any intersection, but can find an attribute with
  // the location In this case this should find the first attribute in the
  // array.
  XCTAssertEqual(attRange4.size(), 1);
  XCTAssertEqual(sampleAtt1, attRange4[0]);
}

- (void)testPushOnEmptyAttribute {
  TextAttributes t1{
      .length = 0,
  };
  // Should be empty at start.
  XCTAssertEqual(t1.attributes.size(), 0);
  t1.pushAttribute(sampleAttStarter);
  XCTAssertEqual(t1.attributes.size(), 1);
  XCTAssertEqual(sampleAttStarter, t1.attributes[0]);
}

- (void)testPushAttributeAtStartOnEmpty {
  TextAttributes t1{
      .length = 11,
  };
  // Should be empty at start.
  XCTAssertEqual(t1.attributes.size(), 0);
  t1.pushAttribute(sampleAtt1);
  // Now we should have two attributes
  XCTAssertEqual(t1.attributes.size(), 2);
  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  // They have to be equal in attributes but different on the range
  XCTAssertTrue(isAttributeEqual(sampleAttStarter, t1.attributes[1]));
  XCTAssertFalse(sampleAttStarter == t1.attributes[1]);
}

- (void)testPushAttributeTheSame {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  // Pushing an attribute of the same properties and that its within another
  // attribute range should not modify anything.
  TextAttribute att1 = {
      .range = Range(0, 1),
      .fontName = "1",
  };

  t1.pushAttribute(att1);

  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  XCTAssertEqual(sampleAtt2, t1.attributes[1]);
  XCTAssertEqual(sampleAtt3, t1.attributes[2]);
  XCTAssertEqual(sampleAtt4, t1.attributes[3]);
  XCTAssertEqual(sampleAtt5, t1.attributes[4]);
}

- (void)testPushAttributeDifferent {
  TextAttributes t1 = sampleAttributes1;

  // Pushing an attribute of the same property, but different value and the same
  // range Should only update that attribute.
  TextAttribute att1 = {
      .range = Range(0, 2),
      .fontName = "3",
  };

  t1.pushAttribute(att1);
  XCTAssertEqual(t1.attributes.size(), 5);
  XCTAssertEqual(att1, t1.attributes[0]);
  XCTAssertEqual(sampleAtt2, t1.attributes[1]);
  XCTAssertEqual(sampleAtt3, t1.attributes[2]);
  XCTAssertEqual(sampleAtt4, t1.attributes[3]);
  XCTAssertEqual(sampleAtt5, t1.attributes[4]);
}

- (void)testPushAttributeThatMerges {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  // Pushing an attribute of the same property, but different value and the same
  // range Should only update that attribute. And if that attribute has the same
  // properties as a contiguous one should be merged.
  TextAttribute att1 = {
      .range = Range(0, 2),
      .fontName = "2",
  };

  TextAttribute mergedAttrib = {
      .range = Range(0, 5),
      .fontName = "2",
  };

  t1.pushAttribute(att1);
  XCTAssertEqual(t1.attributes.size(), 4);
  XCTAssertEqual(mergedAttrib, t1.attributes[0]);
  XCTAssertEqual(sampleAtt3, t1.attributes[1]);
  XCTAssertEqual(sampleAtt4, t1.attributes[2]);
  XCTAssertEqual(sampleAtt5, t1.attributes[3]);
}

- (void)testPushAttributeThatBreaks {
  TextAttributes t1{
      .length = 11,
  };
  // Should be empty at start.
  XCTAssertEqual(t1.attributes.size(), 0);
  t1.pushAttribute(sampleAtt3);
  // Now we should have three attributes, because this one is in the middle.
  XCTAssertEqual(t1.attributes.size(), 3);

  XCTAssertTrue(isAttributeEqual(sampleAttStarter, t1.attributes[0]));
  XCTAssertEqual(sampleAtt3, t1.attributes[1]);
  XCTAssertTrue(isAttributeEqual(sampleAttStarter, t1.attributes[2]));

  XCTAssertTrue(t1.attributes[0].range == Range(0, 5));
  XCTAssertTrue(t1.attributes[2].range == Range(8, 3));
}

- (void)testCreateByPushingAttributes {
  TextAttributes t1{
      .length = 11,
  };

  t1.pushAttribute(sampleAtt1);
  t1.pushAttribute(sampleAtt2);

  TextAttribute x3 = {
      .range = Range(5, 5),
      .fontSize = 1.0,
  };

  TextAttribute x4 = {
      .range = Range(8, 2),
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  t1.pushAttribute(x3);
  t1.pushAttribute(x4);
  t1.pushAttribute(sampleAtt5);

  // This should have the exact same values as sampleAttributes1
  XCTAssertEqual(t1.attributes.size(), sampleAttributes1.attributes.size());
  for (uint i = 0; i < t1.attributes.size(); i++) {
    XCTAssertEqual(t1.attributes[i], sampleAttributes1.attributes[i]);
  }

  // Test Equal operator.
  XCTAssertEqual(t1, sampleAttributes1);

  TextAttribute changeAtt1 = {
      .range = Range(0, 2),
      .fontName = "7",
  };

  t1.pushAttribute(changeAtt1);

  // This should keep the same number of attributes and length, but should be
  // now different
  XCTAssertEqual(t1.attributes.size(), sampleAttributes1.attributes.size());
  XCTAssertNotEqual(t1, sampleAttributes1);
}

- (void)testPushAttributeThatBreaks2 {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  TextAttribute att1 = {
      .range = Range(4, 3),
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex1 = sampleAtt2;
  ex1.range = Range(2, 2);

  TextAttribute ex2 = {
      .range = Range(4, 1),
      .fontName = "2",
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex3 = {
      .range = Range(5, 2),
      .fontSize = 1.,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex4 = sampleAtt3;
  ex4.range = Range(7, 1);

  // This attribute (4,3) Will impact the second (2,3) and third (5,3)
  // attributes And both will be splitted, resulting in a 2 extra attributes.
  t1.pushAttribute(att1);

  XCTAssertEqual(t1.attributes.size(), 7);

  XCTAssertEqual(sampleAtt1, t1.attributes[0]);

  XCTAssertEqual(ex1, t1.attributes[1]);
  XCTAssertEqual(ex2, t1.attributes[2]);
  XCTAssertEqual(ex3, t1.attributes[3]);
  XCTAssertEqual(ex4, t1.attributes[4]);

  XCTAssertEqual(sampleAtt4, t1.attributes[5]);
  XCTAssertEqual(sampleAtt5, t1.attributes[6]);
}

- (void)testPushAttributeThatBreaksAndMerge {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  TextAttribute att1 = {
      .range = Range(4, 5),
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex1 = {
      .range = Range(2, 2),
      .fontName = "2",
  };

  TextAttribute ex2 = {
      .range = Range(4, 1),
      .fontName = "2",
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex3 = {
      .range = Range(5, 5),
      .fontSize = 1.,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  t1.pushAttribute(att1);
  XCTAssertEqual(t1.attributes.size(), 5);

  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  XCTAssertEqual(ex1, t1.attributes[1]);
  XCTAssertEqual(ex2, t1.attributes[2]);
  XCTAssertEqual(ex3, t1.attributes[3]);
  XCTAssertEqual(sampleAtt5, t1.attributes[4]);
}

- (void)testPushEmptyAttribute {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  // Pushing an "empty" attribute should not modify anything.
  TextAttribute att1 = {
      .range = Range(0, 0),
      .textTransform = TextTransformType::Uppercase,
  };

  t1.pushAttribute(att1);

  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  XCTAssertEqual(sampleAtt2, t1.attributes[1]);
  XCTAssertEqual(sampleAtt3, t1.attributes[2]);
  XCTAssertEqual(sampleAtt4, t1.attributes[3]);
  XCTAssertEqual(sampleAtt5, t1.attributes[4]);
}

- (void)testAddingRanges {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.length, 11);

  // Add range at the beginning.
  t1.addRange(Range(0, 3));
  XCTAssertEqual(t1.length, 14);

  // Add range in the middle.
  t1.addRange(Range(10, 2));
  XCTAssertEqual(t1.length, 16);

  // Add range to the end.
  t1.addRange(Range(16, 4));
  XCTAssertEqual(t1.length, 20);

  // Add out of range. should not modify anything
  t1.addRange(Range(21, 4));
  XCTAssertEqual(t1.length, 20);

  // Add an empty  range. should not modify anything
  t1.addRange(Range());
  XCTAssertEqual(t1.length, 20);

  TextAttribute ex1 = sampleAtt1;
  ex1.range = Range(0, 5);

  TextAttribute ex2 = sampleAtt2;
  ex2.range = Range(5, 3);

  TextAttribute ex3 = sampleAtt3;
  ex3.range = Range(8, 5);

  TextAttribute ex4 = sampleAtt4;
  ex4.range = Range(13, 2);

  TextAttribute ex5 = sampleAtt5;
  ex5.range = Range(15, 5);

  XCTAssertEqual(ex1, t1.attributes[0]);
  XCTAssertEqual(ex2, t1.attributes[1]);
  XCTAssertEqual(ex3, t1.attributes[2]);
  XCTAssertEqual(ex4, t1.attributes[3]);
  XCTAssertEqual(ex5, t1.attributes[4]);
}

- (void)testRemovingRanges {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.length, 11);

  // remove range at the beginning.
  t1.removeRange(Range(0, 1));
  XCTAssertEqual(t1.length, 10);

  // remove range in the middle.
  t1.removeRange(Range(5, 2));
  XCTAssertEqual(t1.length, 8);

  // remove range to the end. This will also delete the last attribute.
  t1.removeRange(Range(7, 1));
  XCTAssertEqual(t1.length, 7);

  // Remove an empty  range. should not modify anything
  t1.removeRange(Range());
  XCTAssertEqual(t1.length, 7);

  TextAttribute ex1 = sampleAtt1;
  ex1.range = Range(0, 1);

  TextAttribute ex2 = sampleAtt2;
  ex2.range = Range(1, 3);

  TextAttribute ex3 = sampleAtt3;
  ex3.range = Range(4, 1);

  TextAttribute ex4 = sampleAtt4;
  ex4.range = Range(5, 2);

  XCTAssertEqual(ex1, t1.attributes[0]);
  XCTAssertEqual(ex2, t1.attributes[1]);
  XCTAssertEqual(ex3, t1.attributes[2]);
  XCTAssertEqual(ex4, t1.attributes[3]);

  // Remove everything.
  t1.removeRange(Range(0, 10));
  XCTAssertTrue(t1.attributes.empty());
}

- (void)testRemoveAttribute {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.length, 11);

  // remove attribute.
  t1.removeRange(Range(4, 4));
  XCTAssertEqual(t1.length, 7);

  TextAttribute ex2 = sampleAtt2;
  ex2.range = Range(2, 2);

  TextAttribute ex3 = sampleAtt4;
  ex3.range = Range(4, 2);

  TextAttribute ex4 = sampleAtt5;
  ex4.range = Range(6, 1);

  XCTAssertEqual(t1.attributes.size(), 4);
  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  XCTAssertEqual(ex2, t1.attributes[1]);
  XCTAssertEqual(ex3, t1.attributes[2]);
  XCTAssertEqual(ex4, t1.attributes[3]);
}

- (void)testRemoveAttributesAndMerge {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.length, 11);

  // remove attribute.
  t1.removeRange(Range(2, 8));
  XCTAssertEqual(t1.length, 3);

  TextAttribute ex1 = sampleAtt1;
  ex1.range = Range(0, 3);

  XCTAssertEqual(ex1, t1.attributes[0]);
  XCTAssertEqual(t1.attributes.size(), 1);
}

- (void)testRemoveRangeInTheMiddleOfAttribute {
  TextAttributes t1 = sampleAttributes1;

  // remove attribute.
  t1.removeRange(Range(6, 1));
  XCTAssertEqual(t1.length, 10);

  TextAttribute ex1 = sampleAtt3;
  ex1.range = Range(5, 2);

  TextAttribute ex2 = sampleAtt4;
  ex2.range = Range(7, 2);

  TextAttribute ex3 = sampleAtt5;
  ex3.range = Range(9, 1);

  XCTAssertEqual(t1.attributes.size(), 5);
  XCTAssertEqual(sampleAtt1, t1.attributes[0]);
  XCTAssertEqual(sampleAtt2, t1.attributes[1]);
  XCTAssertEqual(ex1, t1.attributes[2]);
  XCTAssertEqual(ex2, t1.attributes[3]);
  XCTAssertEqual(ex3, t1.attributes[4]);
}

- (void)testForceNewLength {
  TextAttributes t1 = sampleAttributes1;

  // This should have no effect because it's the same length.
  t1.forceNewLength(11);
  XCTAssertEqual(t1.length, 11);
  XCTAssertEqual(t1, sampleAttributes1);

  TextAttribute ex1 = sampleAtt5;
  ex1.range = Range(10, 3);

  // Append to the end.
  t1.forceNewLength(13);
  XCTAssertEqual(t1.length, 13);
  XCTAssertEqual(t1.attributes[4], ex1);

  // Remove from the end.
  t1.forceNewLength(11);
  XCTAssertEqual(t1.length, 11);
  XCTAssertEqual(t1.attributes[4], sampleAtt5);
  // Should be back to the initial state.
  XCTAssertEqual(t1, sampleAttributes1);
}

- (void)testRemoveRangeWhenLeftAndOuterRangesAvailable {
  // There was a crash produced by this incorrect case for removing range.
  // this test would help us to ensure this won't happen again.

  TextAttribute att1 = {
      .range = Range(0, 5),
      .fontName = "1",
  };

  TextAttribute att2 = {
      .range = Range(5, 4),
      .fontName = "2",
  };

  TextAttribute att3 = {
      .range = Range(9, 1),
      .fontName = "3",
  };

  TextAttribute att4 = {
      .range = Range(10, 6),
      .fontName = "4",
  };

  // The main issue was deleting this attribute
  // The resulting value was [2,14] on the left side, which was wrong. because
  // that location is not even on the original attribute range
  TextAttribute att5 = {
      .range = Range(16, 17),
      .fontName = "1",
  };

  TextAttribute att6 = {
      .range = Range(33, 3),
      .fontName = "6",
  };

  TextAttribute att7 = {
      .range = Range(0, 4),
      .fontName = "1",
  };

  TextAttribute att8 = {
      .range = Range(4, 3),
      .fontName = "6",
  };

  TextAttributes t1{
      .length = 36,
      .attributes = {att1, att2, att3, att4, att5, att6},
  };

  TextAttributes t2{
      .length = 7,
      .attributes = {att7, att8},
  };

  t1.removeRange(Range(2, 29));

  XCTAssertEqual(t1.length, t2.length);
  XCTAssertEqual(t1.attributes.size(), t2.attributes.size());
  XCTAssertEqual(t1.attributes[0], t2.attributes[0]);
  XCTAssertEqual(t1.attributes[1], t2.attributes[1]);
}

- (void)testPushSingleAndMultipleAreEquivalent {
  // Pushing single or multiple attributes at once should be equivalent.

  TextAttributes textAttributes = {
      .length = 10,
  };

  const Range range = Range(0, 10);
  textAttributes.pushAttribute({
      .range = range,
      .fontSize = 20.0,
  });
  textAttributes.pushAttribute({
      .range = range,
      .fontName = "Helvetica",
  });
  textAttributes.pushAttribute({
      .range = range,
      .foregroundColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
      .range = range,
      .backgroundColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
      .range = range,
      .strokeColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
      .range = range,
      .strokeWidth = 0.2,
  });
  textAttributes.pushAttribute({
      .range = range,
      .characterSpacing = 10.0,
  });
  textAttributes.pushAttribute({
      .range = range,
      .paragraphSpacing = 14.0,
  });
  textAttributes.pushAttribute({
      .range = range,
      .lineHeight = 12.0,
  });
  textAttributes.pushAttribute({
      .range = range,
      .decoratorStyle = TextDecoratorStyle::UnderlineSingle,
  });

  TextAttribute multipleAttribute = {
      .range = range,
      .fontName = "Helvetica",
      .fontSize = 20.0,
      .strokeWidth = 0.2,
      .characterSpacing = 10.0,
      .lineHeight = 12.0,
      .paragraphSpacing = 14.0,
      .decoratorStyle = TextDecoratorStyle::UnderlineSingle,
      .foregroundColor = GradientColor({0, 0, 0, 1}),
      .backgroundColor = GradientColor({0, 0, 0, 1}),
      .strokeColor = GradientColor({0, 0, 0, 1}),
  };

  TextAttributes textAttributes2 = {
      .length = 10,
  };
  textAttributes2.pushAttribute(multipleAttribute);
  XCTAssertTrue(textAttributes2 == textAttributes);
}

- (void)testPushMultipleAttributesAndMerge {
  TextAttributes t1 = sampleAttributes1;
  XCTAssertEqual(t1.attributes.size(), 5);

  TextAttribute att1 = {
      .range = Range(2, 6),
      .fontSize = 1.0,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex1 = {
      .range = Range(0, 2),
      .fontName = "1",
  };

  TextAttribute ex2 = {
      .range = Range(2, 3),
      .fontName = "2",
      .fontSize = 1.,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex3 = {
      .range = Range(5, 5),
      .fontSize = 1.,
      .foregroundColor = GradientColor({1., 1., 1., 1.}),
  };

  TextAttribute ex4 = {
      .range = Range(10, 1),
      .fontName = "1",
  };

  t1.pushAttribute(att1);

  XCTAssertEqual(t1.attributes.size(), 4);

  XCTAssertEqual(ex1, t1.attributes[0]);
  XCTAssertEqual(ex2, t1.attributes[1]);
  XCTAssertEqual(ex3, t1.attributes[2]);
  XCTAssertEqual(ex4, t1.attributes[3]);
}

- (void)testMergeAttributesSingle {
  // Adding attributes via regular push or with merge attributes should produce
  // the same output.

  TextAttribute a1 = {
      .range = Range(2, 3),
      .fontName = "1",
  };
  TextAttributes t1 = {
      .length = 11,
  };
  t1.pushAttribute(a1);

  TextAttributes tx = {
      .length = 11,
  };
  tx.pushAttribute(a1);

  TextAttribute a2 = {
      .range = Range(4, 3),
      .fontSize = 30.,
  };

  t1.pushAttribute(a2);

  TextAttributes t2 = {
      .length = 7,
  };
  t2.pushAttribute(a2);

  tx.mergeAttributes(t2);

  XCTAssertEqual(t1, tx);
}

- (void)testMergeAttributesMultiple {
  // Adding attributes via regular push or with merge attributes should produce
  // the same output.

  TextAttribute a1 = {
      .range = Range(2, 3),
      .fontName = "1",
  };
  TextAttributes t1 = {
      .length = 11,
  };
  t1.pushAttribute(a1);

  TextAttributes tx = {
      .length = 11,
  };
  tx.pushAttribute(a1);

  TextAttribute a2 = {
      .range = Range(4, 3),
      .fontSize = 30.,
  };

  TextAttribute a3 = {
      .range = Range(1, 4),
      .fontName = "1",
  };

  t1.pushAttribute(a2);
  t1.pushAttribute(a3);

  TextAttributes t2 = {
      .length = 7,
  };
  t2.pushAttribute(a2);
  t2.pushAttribute(a3);

  tx.mergeAttributes(t2);

  TextAttribute ex1 = {
      .range = Range(0, 1),
  };

  TextAttribute ex2 = {
      .range = Range(1, 3),
      .fontName = "1",
  };

  TextAttribute ex3 = {
      .range = Range(4, 1),
      .fontName = "1",
      .fontSize = 30.,
  };

  TextAttribute ex4 = {
      .range = Range(5, 2),
      .fontSize = 30.,
  };

  TextAttribute ex5 = {
      .range = Range(7, 4),
  };

  XCTAssertEqual(t1.attributes.size(), 5);

  XCTAssertEqual(ex1, t1.attributes[0]);
  XCTAssertEqual(ex2, t1.attributes[1]);
  XCTAssertEqual(ex3, t1.attributes[2]);
  XCTAssertEqual(ex4, t1.attributes[3]);
  XCTAssertEqual(ex5, t1.attributes[4]);

  XCTAssertEqual(t1, tx);
}

- (void)testMergeAttributesBiggerSize {
  TextAttribute a1 = {
      .range = Range(0, 11),
      .fontName = "1",
  };
  TextAttributes t1 = {
      .length = 11,
  };
  t1.pushAttribute(a1);

  TextAttributes t2 = {
      .length = 13,
  };
  TextAttribute b1 = {
      .range = Range(0, 6),
      .fontName = "1",
      .fontSize = 23.,
  };

  TextAttribute b2 = {
      .range = Range(6, 7),
      .fontName = "2",
      .fontSize = 23.,
  };
  t2.pushAttribute(b1);
  t2.pushAttribute(b2);

  t1.mergeAttributes(t2);

  XCTAssertEqual(t1.length, 13);
  XCTAssertEqual(t1.attributes.size(), 2);

  XCTAssertEqual(b1, t1.attributes[0]);
  XCTAssertEqual(b2, t1.attributes[1]);
}

// This test makes sure that when we delete the first attribute, we don't have
// an orphan attribute by sliding the current one at the first position/
- (void)testRemoveFirtsSectionOfAttributes {
  TextAttribute a1 = {
      .range = Range(0, 39),
      .fontName = "1",
  };
  TextAttribute a2 = {
      .range = Range(0, 9),
      .fontName = "2",
  };
  TextAttribute b1 = {
      .range = Range(9, 30),
      .fontName = "1",
  };
  TextAttribute c1 = {
      .range = Range(0, 29),
      .fontName = "1",
  };
  TextAttributes t1 = {
      .length = 39,
  };
  t1.pushAttribute(a1);
  t1.pushAttribute(a2);

  XCTAssertEqual(t1.length, 39);
  XCTAssertEqual(t1.attributes.size(), 2);
  XCTAssertEqual(a2, t1.attributes[0]);
  XCTAssertEqual(b1, t1.attributes[1]);

  t1.removeRange(Range(0, 10));

  XCTAssertEqual(t1.length, 29);
  XCTAssertEqual(t1.attributes.size(), 1);
  XCTAssertEqual(c1, t1.attributes[0]);
}

/*
 This tests comes from a bug reported where having these two attributes:
 T1) [0, 14] -> A
 T2) [28, 19] -> A

 Merging T1 + T2 should result in the same as T2 + T1.
 */
- (void)testTwoAttributesAddedInDifferentOrderProduceTheSameResult {
  TextAttribute a1 = {
      .range = Range(0, 14),
      .fontName = "System-Bold",
      .fontSize = 14.0,
  };

  Range range = Range(0, 14);

  TextAttributes t1 = {
      .length = range.maxRange(),
  };

  t1.pushAttribute(a1);

  TextAttribute a2 = {
      .range = Range(28, 19),
      .fontName = "System-Bold",
      .fontSize = 14.0,
  };

  range = Range(28, 19);
  TextAttributes t2 = {
      .length = range.maxRange(),
  };
  t2.pushAttribute(a2);

  TextAttributes textStyle1;
  textStyle1.mergeAttributes(t1);
  textStyle1.mergeAttributes(t2);

  TextAttributes textStyle2;
  textStyle2.mergeAttributes(t2);
  textStyle2.mergeAttributes(t1);

  TextAttribute e1 = {
      .range = Range(0, 14),
      .fontName = "System-Bold",
      .fontSize = 14.0,
  };
  TextAttribute e2 = {
      .range = Range(14, 14),
  };
  TextAttribute e3 = a2;

  XCTAssertEqual(textStyle1.length, 47);
  XCTAssertEqual(textStyle1.attributes.size(), 3);
  XCTAssertEqual(e1, textStyle1.attributes[0]);
  XCTAssertEqual(e2, textStyle1.attributes[1]);
  XCTAssertEqual(e3, textStyle1.attributes[2]);

  XCTAssertEqual(textStyle2.length, 47);
  XCTAssertEqual(textStyle2.attributes.size(), 3);
  XCTAssertEqual(e1, textStyle2.attributes[0]);
  XCTAssertEqual(e2, textStyle2.attributes[1]);
  XCTAssertEqual(e3, textStyle2.attributes[2]);
}

/*
 This test comes from a bug reported where range does not end at the specified
 location Original style: [0, 11] -> A Added style: [2, 6] -> B

 Should result in: [0, 2] -> A, [2, 6] -> B, [6, 11] -> A
 */
- (void)testAttributeRange {
  const Range range1 = Range(0, 11);

  TextAttribute t1 = {
      .range = range1,
      .fontName = "1",
  };

  TextAttributes sampleAttributes = {
      .length = range1.maxRange(), // to mirror how text_style_patches adds a
                                   // new text style
      .attributes = {t1},
  };

  // Pushing an attribute
  TextAttribute att1 = {
      .range = Range(2, 4),
      .fontName = "3",
  };

  sampleAttributes.pushAttribute(att1);
  XCTAssertEqual(sampleAttributes.attributes.size(), 3);
  XCTAssertEqual("1", sampleAttributes.attributes[0].fontName);
  XCTAssertEqual("3", sampleAttributes.attributes[1].fontName);
  XCTAssertEqual("1", sampleAttributes.attributes[2].fontName);
}

#pragma mark - Font value (variable fonts)

// A variable font round-trips through the Unstructured representation as a
// single "font" Map.
- (void)testVariableFontUnstructuredRoundTrip {
  const Unstructured fontValue = _sampleFontValue();
  TextAttribute a = {
      .range = Range(0, 5),
      .fontName = "Nunito",
  };
  a.fontDescriptor = fontValue;
  const TextAttributes attributes = {.length = 5, .attributes = {a}};

  const TextAttributes roundTripped =
      textAttributesFromUnstructured(attributes.asUnstructured(), 5);

  XCTAssertEqual(roundTripped.attributes.size(), 1);
  XCTAssertEqual(roundTripped.attributes[0].fontName, "Nunito");
  XCTAssertTrue(roundTripped.attributes[0].fontDescriptor == fontValue);
}

- (void)testVariableFontFlatbufferRoundTrip {
  const Unstructured fontValue = _sampleFontValue();
  TextAttribute a = {
      .range = Range(0, 5),
      .fontName = "Nunito",
  };
  a.fontDescriptor = fontValue;
  const TextAttributes attributes = {.length = 5, .attributes = {a}};

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, attributes));
  const TextAttributes roundTripped =
      unpack(GetTextAttributesF(builder.GetBufferPointer()));

  XCTAssertEqual(roundTripped.attributes.size(), 1);
  XCTAssertEqual(roundTripped.attributes[0].fontName, "Nunito");
  XCTAssertTrue(roundTripped.attributes[0].fontDescriptor == fontValue);
}

// A static font (no variations) stays a plain string with an empty descriptor,
// in both serializations — byte-identical to pre-variable-font behavior.
- (void)testStaticFontRoundTripsAsString {
  TextAttribute a = {
      .range = Range(0, 5),
      .fontName = "Helvetica",
  };
  const TextAttributes attributes = {.length = 5, .attributes = {a}};

  const TextAttributes fromUnstructured =
      textAttributesFromUnstructured(attributes.asUnstructured(), 5);
  XCTAssertEqual(fromUnstructured.attributes[0].fontName, "Helvetica");
  XCTAssertTrue(
      fromUnstructured.attributes[0].fontDescriptor == Unstructured());

  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, attributes));
  const TextAttributes fromFlatbuffer =
      unpack(GetTextAttributesF(builder.GetBufferPointer()));
  XCTAssertEqual(fromFlatbuffer.attributes[0].fontName, "Helvetica");
  XCTAssertTrue(fromFlatbuffer.attributes[0].fontDescriptor == Unstructured());
}

// Parsing a hand-built run whose "font" is a bare STRING (an older file, or a
// string wired straight into the font port) must yield the name with an empty
// descriptor — the value need not be a Map.
- (void)testParsesBareStringFontValue {
  const Unstructured::Map run = {
      {"range",
       Unstructured::Map{
           {"location", Unstructured((Integer)0)},
           {"length", Unstructured((Integer)5)}}},
      {"font", Unstructured(std::string("Helvetica-Bold"))},
  };
  const Unstructured::Array runs = {Unstructured(run)};

  const TextAttributes parsed =
      textAttributesFromUnstructured(Unstructured(runs), 5);

  XCTAssertEqual(parsed.attributes.size(), 1);
  XCTAssertEqual(parsed.attributes[0].fontName, "Helvetica-Bold");
  XCTAssertTrue(parsed.attributes[0].fontDescriptor == Unstructured());
}

// The "font" key holds a single value: a string for static fonts, a Map for
// variable fonts. There is no separate "fontVariations" sidecar key.
- (void)testAsUnstructuredFontKeyShape {
  TextAttribute staticFont = {
      .range = Range(0, 5),
      .fontName = "Helvetica",
  };
  const Unstructured staticRun = staticFont.asUnstructured();
  const Unstructured::Map& staticMap = staticRun.asMap();
  XCTAssertTrue(staticMap.at("font").type() == Unstructured::Type::STRING);
  XCTAssertEqual(staticMap.at("font").asString(), "Helvetica");
  XCTAssertTrue(staticMap.find("fontVariations") == staticMap.end());

  TextAttribute variableFont = {
      .range = Range(0, 5),
      .fontName = "Nunito",
  };
  variableFont.fontDescriptor = _sampleFontValue();
  const Unstructured variableRun = variableFont.asUnstructured();
  const Unstructured::Map& variableMap = variableRun.asMap();
  XCTAssertTrue(variableMap.at("font").type() == Unstructured::Type::MAP);
  XCTAssertTrue(variableMap.at("font") == _sampleFontValue());
  XCTAssertTrue(variableMap.find("fontVariations") == variableMap.end());
}

- (void)testEqualityAndHashIncludeFontValue {
  TextAttribute base = {
      .range = Range(0, 5),
      .fontName = "Nunito",
  };
  TextAttribute withValue = base;
  withValue.fontDescriptor = _sampleFontValue();
  TextAttribute withSameValue = base;
  withSameValue.fontDescriptor = _sampleFontValue();

  XCTAssertFalse(isAttributeEqual(base, withValue));
  XCTAssertTrue(base != withValue);
  XCTAssertTrue(isAttributeEqual(withValue, withSameValue));

  const std::hash<TextAttribute> hasher;
  XCTAssertNotEqual(hasher(base), hasher(withValue));
  XCTAssertEqual(hasher(withValue), hasher(withSameValue));
}

@end
