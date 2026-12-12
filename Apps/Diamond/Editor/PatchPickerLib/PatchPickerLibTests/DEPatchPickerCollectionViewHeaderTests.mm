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

#import <DYDesktop/DYLabel.h>
#import <EditorLib/DEPatchPickerCollectionViewHeader.h>

#pragma mark - Test Class

@interface DEPatchPickerCollectionViewHeaderTests : XCTestCase
@end

@implementation DEPatchPickerCollectionViewHeaderTests {
  DEPatchPickerCollectionViewHeader *_header;
}

- (void)setUp
{
  [super setUp];
  _header = [self _createHeaderWithFrame:NSMakeRect(0, 0, 200, 31)];
}

- (void)tearDown
{
  _header = nil;
  [super tearDown];
}

#pragma mark - setSectionText:

- (void)testSetSectionText_CreatesFormattedAttributedStringFromInputText
{
  NSString *text = @"My Section";
  _header.sectionText = text;

  DYLabel *sectionLabel = [self _sectionLabel];
  NSAttributedString *attrString = sectionLabel.attributedString;

  // Verify the input text is propagated to the label
  XCTAssertEqualObjects(attrString.string, text, @"Label should display the section text");

  // Verify that formatting attributes are applied uniformly across the entire string
  NSRange effectiveRange;
  NSDictionary *attributes = [attrString attributesAtIndex:0 effectiveRange:&effectiveRange];
  XCTAssertEqual(effectiveRange.length, text.length, @"Formatting attributes should span the entire text");
  XCTAssertNotNil(attributes[NSFontAttributeName], @"setSectionText: should apply a font attribute");
  XCTAssertNotNil(attributes[NSForegroundColorAttributeName],
                  @"setSectionText: should apply a foreground color attribute");
}

- (void)testSetSectionText_UpdatesLabelOnSubsequentCalls
{
  _header.sectionText = @"First";
  _header.sectionText = @"Second";

  XCTAssertEqualObjects(_header.sectionText, @"Second", @"sectionText property should reflect the latest value");

  DYLabel *sectionLabel = [self _sectionLabel];
  XCTAssertEqualObjects(
    sectionLabel.attributedString.string, @"Second", @"Label should display the updated section text");
}

#pragma mark - Helpers

- (DYLabel *)_sectionLabel
{
  NSObject *sectionLabel = [_header valueForKey:@"_sectionLabel"];
  if (![sectionLabel isKindOfClass:DYLabel.class]) {
    XCTFail(@"Expected _sectionLabel to be a DYLabel");
    return nil;
  }

  return static_cast<DYLabel *>(sectionLabel);
}

- (DEPatchPickerCollectionViewHeader *)_createHeaderWithFrame:(NSRect)frame
{
  // Transfer alloc's +1 out of ARC so init can consume it without ARC double-releasing.
  void *rawHeader = (__bridge_retained void *)[DEPatchPickerCollectionViewHeader alloc];
  SEL sel = @selector(initWithFrame:);
  NSInvocation *inv =
    [NSInvocation invocationWithMethodSignature:[(__bridge id)rawHeader methodSignatureForSelector:sel]];
  inv.selector = sel;
  inv.target = (__bridge id)rawHeader;
  [inv setArgument:&frame atIndex:2];
  [inv invoke];
  // init consumed the +1 from alloc and returned a new +1.
  // Transfer ownership of the result to ARC via __bridge_transfer.
  void *rawResult = NULL;
  [inv getReturnValue:&rawResult];
  return (__bridge_transfer DEPatchPickerCollectionViewHeader *)rawResult;
}

@end
