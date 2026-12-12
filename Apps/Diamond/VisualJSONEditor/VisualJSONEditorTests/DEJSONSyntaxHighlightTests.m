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

#import <JSONSourceEditor/DEJSONSyntaxHighlighter.h>

@interface DEJSONSyntaxHighlightTests : XCTestCase
@property (nonatomic, strong) DEJSONSyntaxHighlighter *syntaxHighlighter;
@end

@implementation DEJSONSyntaxHighlightTests

- (void)setUp
{
  [super setUp];
  self.syntaxHighlighter = [DEJSONSyntaxHighlighter syntaxHighlighter];
}

- (void)testSimpleValueJSON
{
  NSString *text = @"true";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 1, @"There has to be one highlight");

  DEJSONHighlightComponent *component = highlights.firstObject;

  XCTAssertTrue(NSEqualRanges(component.range, NSMakeRange(0, 4)), @"Range missmatch");
  XCTAssertEqualObjects(
    component.attribute, self.syntaxHighlighter.numberAttributes, @"The Attribute should be number/keyword");
}

- (void)testWrongKeywordJSON
{
  NSString *text = @"False";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 1, @"There has to be one highlight");

  DEJSONHighlightComponent *component = highlights.firstObject;

  XCTAssertTrue(NSEqualRanges(component.range, NSMakeRange(0, 5)), @"Range missmatch");
  XCTAssertEqualObjects(component.attribute,
                        self.syntaxHighlighter.errorAttributes,
                        @"The Attribute should be an error, False is not valid, should be false");
}

- (void)testWrongObjectJSON
{
  // This is not valid, because all objects need a key-value pair.
  // An Object cannot have just a single value
  NSString *text = @"{\"hello\"}";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 2, @"There has to be two highlights");

  DEJSONHighlightComponent *component1 = highlights[0];
  DEJSONHighlightComponent *component2 = highlights[1];

  XCTAssertTrue(NSEqualRanges(component1.range, NSMakeRange(1, 7)), @"Range missmatch");
  XCTAssertEqualObjects(component1.attribute, self.syntaxHighlighter.valueAttributes, @"Must be Value Attribute");

  // The last token should point the error.
  XCTAssertTrue(NSEqualRanges(component2.range, NSMakeRange(8, 1)), @"Range missmatch");
  XCTAssertEqualObjects(component2.attribute, self.syntaxHighlighter.errorAttributes, @"Must be Value Attribute");
}

- (void)testMissingCommaWithinArray
{
  // Here we're missing a comma between the first element "one" and 2
  NSString *text = @"[\"one\" 2, 3,]";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 4, @"There has to be two highlights");

  DEJSONHighlightComponent *component1 = highlights[0];
  DEJSONHighlightComponent *component2 = highlights[1];
  DEJSONHighlightComponent *component3 = highlights[2];
  DEJSONHighlightComponent *component4 = highlights[3];

  XCTAssertTrue(NSEqualRanges(component1.range, NSMakeRange(1, 5)), @"Range missmatch");
  XCTAssertEqualObjects(component1.attribute, self.syntaxHighlighter.valueAttributes, @"Must be Value Attribute");

  // One of this two components should have an error
  XCTAssertTrue([component2.attribute isEqual:self.syntaxHighlighter.errorAttributes] ||
                  [component3.attribute isEqual:self.syntaxHighlighter.errorAttributes],
                @"Error Found");

  XCTAssertTrue(NSEqualRanges(component2.range, NSMakeRange(7, 1)), @"Range missmatch");
  XCTAssertTrue(NSEqualRanges(component3.range, NSMakeRange(7, 1)), @"Range missmatch");

  XCTAssertTrue(NSEqualRanges(component4.range, NSMakeRange(10, 1)), @"Range missmatch");
  XCTAssertEqualObjects(component4.attribute, self.syntaxHighlighter.numberAttributes, @"Must be Number Attribute");
}

- (void)testValidNumbers
{
  // All here, valid numbers
  NSString *text = @"[-2.5e+7, 3.1415926, 1923, -40]";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 4, @"There has to be two highlights");

  DEJSONHighlightComponent *component1 = highlights[0];
  DEJSONHighlightComponent *component2 = highlights[1];
  DEJSONHighlightComponent *component3 = highlights[2];
  DEJSONHighlightComponent *component4 = highlights[3];

  XCTAssertTrue(NSEqualRanges(component1.range, NSMakeRange(1, 7)), @"Range missmatch");
  XCTAssertEqualObjects(component1.attribute, self.syntaxHighlighter.numberAttributes, @"Must be Number Attribute");

  XCTAssertTrue(NSEqualRanges(component2.range, NSMakeRange(10, 9)), @"Range missmatch");
  XCTAssertEqualObjects(component2.attribute, self.syntaxHighlighter.numberAttributes, @"Must be Number Attribute");

  XCTAssertTrue(NSEqualRanges(component3.range, NSMakeRange(21, 4)), @"Range missmatch");
  XCTAssertEqualObjects(component3.attribute, self.syntaxHighlighter.numberAttributes, @"Must be Number Attribute");

  XCTAssertTrue(NSEqualRanges(component4.range, NSMakeRange(27, 3)), @"Range missmatch");
  XCTAssertEqualObjects(component4.attribute, self.syntaxHighlighter.numberAttributes, @"Must be Number Attribute");
}

- (void)testNotValidNumbers
{
  // All here, not valid numbers
  NSString *text = @"[-2.5E+7.1, .1415926, D23FB, +40]";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertGreaterThanOrEqual(highlights.count, 4, @"There has to be at least 4 highlights");

  for (DEJSONHighlightComponent *component in highlights) {
    XCTAssertEqualObjects(component.attribute, self.syntaxHighlighter.errorAttributes, @"Must be Error Attribute");
  }
}

- (void)testNestedObjects
{
  // Testing a nested object for keys
  NSString *text = @"{\"key1\":{\"key1.1\":{\"key1.1.1\":[\"one\",\"two\",\"three\",{\"keyarray\":true}]}}}";

  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertGreaterThanOrEqual(highlights.count, 8, @"There has to be at least 8 highlights");

  DEJSONHighlightComponent *component1 = highlights[0];
  DEJSONHighlightComponent *component2 = highlights[1];
  DEJSONHighlightComponent *component3 = highlights[2];
  DEJSONHighlightComponent *component4 = highlights[3];
  DEJSONHighlightComponent *component5 = highlights[4];
  DEJSONHighlightComponent *component6 = highlights[5];
  DEJSONHighlightComponent *component7 = highlights[6];
  DEJSONHighlightComponent *component8 = highlights[7];

  // One of this two components should have an error
  XCTAssertTrue([component1.attribute isEqual:self.syntaxHighlighter.keyAttributes] &&
                  [component2.attribute isEqual:self.syntaxHighlighter.keyAttributes] &&
                  [component3.attribute isEqual:self.syntaxHighlighter.keyAttributes] &&
                  [component7.attribute isEqual:self.syntaxHighlighter.keyAttributes],
                @"All Keys");

  XCTAssertTrue(NSEqualRanges(component1.range, NSMakeRange(1, 6)), @"Range missmatch");
  XCTAssertTrue(NSEqualRanges(component2.range, NSMakeRange(9, 8)), @"Range missmatch");
  XCTAssertTrue(NSEqualRanges(component3.range, NSMakeRange(19, 10)), @"Range missmatch");
  XCTAssertTrue(NSEqualRanges(component7.range, NSMakeRange(52, 10)), @"Range missmatch");

  XCTAssertTrue(![component4.attribute isEqual:self.syntaxHighlighter.errorAttributes] &&
                  ![component5.attribute isEqual:self.syntaxHighlighter.errorAttributes] &&
                  ![component6.attribute isEqual:self.syntaxHighlighter.errorAttributes] &&
                  ![component8.attribute isEqual:self.syntaxHighlighter.errorAttributes],
                @"No Error Highlights");
}

- (void)testDoubleComma
{
  NSString *text = @"{\"key1\":\"value1\", \"key2\":\"value2\",  ,\"key3\" : \"value3\"}";
  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertGreaterThanOrEqual(highlights.count, 5, @"There has to be at least 5 highlights");

  DEJSONHighlightComponent *componentDoubleComma = highlights[4];
  XCTAssertEqualObjects(
    componentDoubleComma.attribute, self.syntaxHighlighter.errorAttributes, @"Must be an Error Attribute");
  XCTAssertTrue(NSEqualRanges(componentDoubleComma.range, NSMakeRange(36, 1)), @"Range missmatch");
}

- (void)testNonStringKey
{
  NSString *text = @"{123:\"void\"}";
  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertGreaterThanOrEqual(highlights.count, 3, @"There has to be at least 3 highlights");

  DEJSONHighlightComponent *componentBadKey = highlights[1];
  XCTAssertEqualObjects(
    componentBadKey.attribute, self.syntaxHighlighter.errorAttributes, @"Must be an Error Attribute");
  XCTAssertTrue(NSEqualRanges(componentBadKey.range, NSMakeRange(4, 1)), @"Range missmatch");
}

- (void)testIgnoreTokensInsideQuotationMarks
{
  NSString *text = @"\"[]{}\\\",false, true\"";
  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];

  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  XCTAssertEqual(highlights.count, 1, @"There has to be one highlight");

  DEJSONHighlightComponent *component = highlights.firstObject;

  XCTAssertTrue(NSEqualRanges(component.range, NSMakeRange(0, 20)), @"Range missmatch");
  XCTAssertEqualObjects(
    component.attribute, self.syntaxHighlighter.valueAttributes, @"The Attribute should be a value");
}

- (void)testNestedArrays
{
  NSString *text =
    @"[ [ [ 0.5, 0 ], [ 0.916666666665, 1 ] ], [ [ 0.08333333333500001, 0 ], [ 0.5, 1 ] ], [ [ 0.5, 0 ], [ 0.916666666665, 1 ] ], [ [ 0.08333333333500001, 0 ], [ 0.51, 1 ] ], [ [ 0.49, 0 ], [ 0.916666666665, 1 ] ] ]";
  NSArray *highlights = [self.syntaxHighlighter highlightComponentsFromString:text];
  XCTAssertNotNil(highlights, @"Highlights shouldn't be nil");
  for (DEJSONHighlightComponent *component in highlights) {
    XCTAssertNotEqualObjects(
      component.attribute, self.syntaxHighlighter.errorAttributes, @"This is a valid JSON, no errors should be found");
  }
}

@end
