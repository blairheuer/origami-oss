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

#import <JSONSourceEditor/DEJSONSourceEditor.h>

NS_ASSUME_NONNULL_BEGIN

@interface DETextLinkMatch : NSObject
@property (nonatomic, readonly, copy) NSURL *url;
@end

@interface DEJSONSourceEditor (URLDetectionTests)
- (NSArray<DETextLinkMatch *> *)_generateLinkMatchesWithRect;
@end

@interface DEJSONSourceEditorURLDetectionTests : XCTestCase
@end

@implementation DEJSONSourceEditorURLDetectionTests

- (NSArray<NSString *> *)_detectedURLsInString:(NSString *)string
{
  DEJSONSourceEditor *const editor = [[DEJSONSourceEditor alloc] initWithFrame:NSMakeRect(0, 0, 400, 400)];
  editor.string = string;

  NSMutableArray<NSString *> *const URLs = [NSMutableArray array];
  for (DETextLinkMatch *const match in [editor _generateLinkMatchesWithRect]) {
    [URLs addObject:match.url.absoluteString];
  }
  return URLs;
}

- (void)testDetectsHTTPAndHTTPSLinks
{
  XCTAssertEqualObjects([self _detectedURLsInString:@"http://example.com https://example.org/path"],
                        (@[ @"http://example.com", @"https://example.org/path" ]));
}

- (void)testDetectsSchemeLessWebLinks
{
  // The system link detector adds `http://` on older macOS versions and `https://` on newer ones.
  NSArray<NSString *> *const URLs = [self _detectedURLsInString:@"Visit example.com"];
  XCTAssertTrue(
    [URLs isEqualToArray:@[ @"http://example.com" ]] || [URLs isEqualToArray:@[ @"https://example.com" ]], @"%@", URLs);
}

- (void)testRejectsNonWebSchemes
{
  XCTAssertEqualObjects(
    [self _detectedURLsInString:@"fb://profile/123 file:///tmp/prototype.origami https://example.com"],
    (@[ @"https://example.com" ]));
}

@end

NS_ASSUME_NONNULL_END
