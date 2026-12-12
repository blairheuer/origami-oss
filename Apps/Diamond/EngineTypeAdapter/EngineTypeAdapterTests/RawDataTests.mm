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

#import <EngineTypeAdapter/objc_interop.h>

using namespace diamond;

@interface RawDataTests : XCTestCase

@end

@implementation RawDataTests

- (void)testConvertRawDataToNSData
{
  std::string s = "Hello World!";
  engine::RawData rawData = engine::RawData(folly::IOBuf::copyBuffer(s));
  NSData *data = toNSData(rawData);
  XCTAssertNotNil(data);
  XCTAssertEqual(data.length, rawData.getLength());
  NSString *nStr = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
  XCTAssertTrue([nStr isEqualToString:@"Hello World!"]);
}

- (void)testConvertEmptyRawDataToNSData
{
  engine::RawData rawData;
  XCTAssertTrue(rawData.isEmpty());
  NSData *data = toNSData(rawData);
  XCTAssertEqual(data.length, 0);
}

- (void)testConvertNSDataToRawData
{
  NSString *nStr = @"Hello World!";
  NSData *data = [nStr dataUsingEncoding:NSUTF8StringEncoding];
  engine::RawData rawData = fromNSData(data);
  XCTAssertEqual(data.length, rawData.getLength());
  XCTAssertEqual(rawData.toString(), "Hello World!");
  // Release NSData.
  data = nil;
  XCTAssertNil(data);
  // rawData should still have its data because it is a hard copy.
  XCTAssertEqual(rawData.toString(), "Hello World!");
}

- (void)testConvertEmptyNSDataToRawData
{
  NSData *data = [NSData data];
  XCTAssertEqual(data.length, 0);
  engine::RawData rawData = fromNSData(data);
  XCTAssertTrue(rawData.isEmpty());
}

- (void)testConvertNullNSDataToRawData
{
  NSData *data = nil;
  engine::RawData rawData = fromNSData(data);
  XCTAssertTrue(rawData.isEmpty());
}

@end
