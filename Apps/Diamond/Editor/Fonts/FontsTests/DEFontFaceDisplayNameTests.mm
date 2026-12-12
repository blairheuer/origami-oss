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

#import <Fonts/DEFontFaceDisplayName.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEFontFaceDisplayNameTests : XCTestCase
@end

@implementation DEFontFaceDisplayNameTests

- (void)testRegularFaceUsesFamilyName
{
  XCTAssertEqualObjects(DEFontFaceDisplayName(@"Example", 0, [NSSet set]), @"Example");
}

- (void)testIndependentTraitsAreIncluded
{
  const CTFontSymbolicTraits traits = kCTFontItalicTrait | kCTFontBoldTrait | kCTFontCondensedTrait;
  XCTAssertEqualObjects(DEFontFaceDisplayName(@"Example", traits, [NSSet set]), @"Example Italic Bold Condensed");
}

- (void)testVariableAxesSuppressEquivalentTraits
{
  const CTFontSymbolicTraits traits = kCTFontItalicTrait | kCTFontBoldTrait | kCTFontExpandedTrait;
  NSSet<NSString *> *const axes = [NSSet setWithObjects:@"ital", @"wght", @"wdth", nil];
  XCTAssertEqualObjects(DEFontFaceDisplayName(@"Example", traits, axes), @"Example");
}

- (void)testSlantAxisSuppressesItalicTrait
{
  XCTAssertEqualObjects(DEFontFaceDisplayName(@"Example", kCTFontItalicTrait, [NSSet setWithObject:@"slnt"]),
                        @"Example");
}

- (void)testDuplicateLabelsAreNumberedDeterministically
{
  NSArray<NSString *> *const labels = @[ @"Example", @"Example", @"Example Italic", @"Example" ];
  XCTAssertEqualObjects(DEDisambiguatedFontDisplayNames(labels),
                        (@[ @"Example", @"Example (2)", @"Example Italic", @"Example (3)" ]));
}

@end

NS_ASSUME_NONNULL_END
