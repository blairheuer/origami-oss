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

#import "DEJImagePlugin.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEJImagePluginTests : XCTestCase
@end

@implementation DEJImagePluginTests

- (void)testDetectsDataURIPNG
{
  NSString *dataURI =
    @"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAKYAAACYCAYAAABu+JKyAAAAAXNSR0IArs4c6QAAAJZlWElmTU0AKg";
  DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:dataURI];
  XCTAssertEqual(format, DEJImageFormatPNG, @"Should detect PNG from data URI");
}

- (void)testDetectsRawBase64PNG
{
  NSString *raw = @"iVBORw0KGgoAAAANSUhEUgAAAKYAAACYCAYAAABu+JKyAAAAAXNSR0IArs4c6QAAAJZlWElmTU0AKg";
  DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:raw];
  XCTAssertEqual(format, DEJImageFormatPNG, @"Should detect PNG from raw base64");
}

- (void)testDataURIPNGCanBeHandled
{
  DEJImagePlugin *plugin = [[DEJImagePlugin alloc] init];
  NSString *dataURI =
    @"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAKYAAACYCAYAAABu+JKyAAAAAXNSR0IArs4c6QAAAJZlWElmTU0AKg";
  XCTAssertTrue([plugin canHandleValue:dataURI], @"Plugin should handle data URI PNG");
}

- (void)testDataURIPNGNameIsPNG
{
  NSString *dataURI =
    @"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAKYAAACYCAYAAABu+JKyAAAAAXNSR0IArs4c6QAAAJZlWElmTU0AKg";
  DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:dataURI];
  NSString *name = [DEJImagePlugin nameForImageFormat:format];
  XCTAssertEqualObjects(name, @"PNG");
}

- (void)testRejectsNonImageDataURI
{
  NSString *textURI = @"data:text/plain;base64,SGVsbG8gV29ybGQ=";
  DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:textURI];
  XCTAssertEqual(format, DEJImageFormatUnknown, @"Should not detect image from text data URI");
}

@end

NS_ASSUME_NONNULL_END
