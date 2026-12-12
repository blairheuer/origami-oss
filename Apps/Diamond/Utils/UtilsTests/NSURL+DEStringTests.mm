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

#import <Utils/NSURL+DEString.h>

@interface NSURL_DEStringTests : XCTestCase
@end

@implementation NSURL_DEStringTests

- (void)testRejectingKeepsValidURLs
{
  NSString *const string = @"https://user@example.com:8080/a-b._~/c?q=1&r=x+y;z=!$'()*,#frag";
  XCTAssertEqualObjects(DEURLFromStringRejectingInvalidCharacters(string).absoluteString, string);
  XCTAssertEqualObjects(DEURLFromStringRejectingInvalidCharacters(@"localhost:8080").absoluteString, @"localhost:8080");
}

- (void)testRejectingAcceptsPercentEscapes
{
  XCTAssertEqualObjects(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/a%20b%2F").absoluteString,
                        @"https://example.com/a%20b%2F");
}

- (void)testRejectingReturnsNilForInvalidCharacters
{
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/a b"));
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"my host"));
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/café"));
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/\"quoted\""));
}

- (void)testRejectingReturnsNilForIncompletePercentEscapes
{
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/100%"));
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/%2"));
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(@"https://example.com/%zz"));
}

- (void)testRejectingReturnsNilForNilString
{
  XCTAssertNil(DEURLFromStringRejectingInvalidCharacters(nil));
}

- (void)testEncodingKeepsValidURLs
{
  NSString *const string = @"https://user@example.com:8080/a-b._~/c?q=1&r=x+y;z=!$'()*,#frag";
  XCTAssertEqualObjects(DEURLFromStringEncodingInvalidCharacters(string).absoluteString, string);
}

- (void)testEncodingEncodesInvalidCharacters
{
  XCTAssertEqualObjects(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/a b?q=c d").absoluteString,
                        @"https://example.com/a%20b?q=c%20d");
  XCTAssertEqualObjects(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/café").absoluteString,
                        @"https://example.com/caf%C3%A9");
}

- (void)testEncodingKeepsPercentEscapes
{
  XCTAssertEqualObjects(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/a%20b c").absoluteString,
                        @"https://example.com/a%20b%20c");
}

- (void)testEncodingReturnsNilForIncompletePercentEscapes
{
  XCTAssertNil(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/100%"));
  XCTAssertNil(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/%zz"));
  XCTAssertNil(DEURLFromStringEncodingInvalidCharacters(@"https://example.com/50% off"));
}

- (void)testEncodingReturnsNilForNilString
{
  XCTAssertNil(DEURLFromStringEncodingInvalidCharacters(nil));
}

@end
