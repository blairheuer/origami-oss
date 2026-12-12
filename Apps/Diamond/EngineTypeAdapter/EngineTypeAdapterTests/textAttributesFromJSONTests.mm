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

#import <Foundation/Foundation.h>
#import <XCTest/XCTest.h>

#import <EngineTypeAdapter/textAttributesFromJSON.h>

using namespace diamond;
using namespace diamond::engine;

@interface TextUtilsTest : XCTestCase

@end

@implementation TextUtilsTest

- (void)testNoAttributes
{
  NSString *testString = @"testString";

  TextAttributes textAttributes = {
    .length = testString.length,
  };

  NSArray<NSDictionary *> *textAttributesJSON = nil;

  TextAttributes convertedTextAttributes = textAttributesFromJSON(testString, textAttributesJSON);

  XCTAssertTrue(textAttributes == convertedTextAttributes);
}

- (void)testSingleAttribute
{
  NSString *testString = @"testString";

  TextAttributes textAttributes = {
    .length = testString.length,
  };

  const Range range = Range(0, testString.length);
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
  textAttributes.pushAttribute({
    .range = range,
    .textTransform = TextTransformType::None,
  });

  NSArray<NSDictionary *> *textAttributesJSON = @[
    @{
      @"range" : @ {
        @"location" : @(range.location),
        @"length" : @(range.length),
      },
      @"fontPostscriptName" : @"Helvetica",
      @"fontSize" : @20.0,
      @"textColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"backgroundColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"strokeColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"strokeWidth" : @0.2,
      @"characterSpacing" : @10.0,
      @"lineHeight" : @12.0,
      @"paragraphSpacing" : @14.0,
      @"underline" : @"single",
      @"textTransform" : @"none",
    },
  ];

  TextAttributes convertedTextAttributes = textAttributesFromJSON(testString, textAttributesJSON);
  XCTAssertTrue(textAttributes == convertedTextAttributes);
}

- (void)testMultipleAttributes
{
  NSString *testString = @"testString";

  TextAttributes textAttributes = {
    .length = testString.length,
  };

  const Range range1 = Range(0, 4); // test
  const Range range2 = Range(4, 6); // String

  textAttributes.pushAttribute({
    .range = range1,
    .fontSize = 20.0,
  });
  textAttributes.pushAttribute({
    .range = range1,
    .fontName = "Helvetica",
  });
  textAttributes.pushAttribute({
    .range = range1,
    .foregroundColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
    .range = range1,
    .backgroundColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
    .range = range1,
    .strokeColor = GradientColor({0, 0, 0, 1}),
  });
  textAttributes.pushAttribute({
    .range = range1,
    .strokeWidth = 0.2,
  });

  textAttributes.pushAttribute({
    .range = range2,
    .characterSpacing = 10.0,
  });
  textAttributes.pushAttribute({
    .range = range2,
    .paragraphSpacing = 14.0,
  });
  textAttributes.pushAttribute({
    .range = range2,
    .lineHeight = 12.0,
  });
  textAttributes.pushAttribute({
    .range = range2,
    .decoratorStyle = TextDecoratorStyle::UnderlineSingle,
  });
  textAttributes.pushAttribute({
    .range = range2,
    .textTransform = TextTransformType::None,
  });

  NSArray<NSDictionary *> *textAttributesJSON = @[
    @{
      @"range" : @ {
        @"location" : @(range1.location),
        @"length" : @(range1.length),
      },
      @"fontPostscriptName" : @"Helvetica",
      @"fontSize" : @20.0,
      @"textColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"backgroundColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"strokeColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
      @"strokeWidth" : @0.2,
    },
    @{
      @"range" : @ {
        @"location" : @(range2.location),
        @"length" : @(range2.length),
      },
      @"characterSpacing" : @10.0,
      @"lineHeight" : @12.0,
      @"paragraphSpacing" : @14.0,
      @"underline" : @"single",
      @"textTransform" : @"none",
    },
  ];

  TextAttributes convertedTextAttributes = textAttributesFromJSON(testString, textAttributesJSON);

  XCTAssertTrue(textAttributes == convertedTextAttributes);
}

@end
