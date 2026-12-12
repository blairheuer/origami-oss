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

#import <diamond/utils/format.h>

using diamond::format::humanReadableBytes;

@interface FormatUtilsTests : XCTestCase

@end

@implementation FormatUtilsTests

- (void)test_humanReadableBytes_bytes {
  // Test values less than 1 KB
  XCTAssertEqual(humanReadableBytes(0), "0.00 B");
  XCTAssertEqual(humanReadableBytes(1), "1.00 B");
  XCTAssertEqual(humanReadableBytes(512), "512.00 B");
  XCTAssertEqual(humanReadableBytes(1023), "1023.00 B");
}

- (void)test_humanReadableBytes_kilobytes {
  // Test values in KB range
  XCTAssertEqual(humanReadableBytes(1024), "1.00 KB");
  XCTAssertEqual(humanReadableBytes(1536), "1.50 KB");
  XCTAssertEqual(humanReadableBytes(524288), "512.00 KB");
  XCTAssertEqual(humanReadableBytes(1024 * 1000 - 10), "999.99 KB");
}

- (void)test_humanReadableBytes_megabytes {
  // Test values in MB range
  XCTAssertEqual(humanReadableBytes(1048576), "1.00 MB");
  XCTAssertEqual(humanReadableBytes(1572864), "1.50 MB");
  XCTAssertEqual(humanReadableBytes(11010048), "10.50 MB");
  XCTAssertEqual(humanReadableBytes(1024 * 1024 * 1000 - 10000), "999.99 MB");
}

- (void)test_humanReadableBytes_gigabytes {
  // Test values in GB range
  XCTAssertEqual(humanReadableBytes(1073741824), "1.00 GB");
  XCTAssertEqual(humanReadableBytes(2684354560), "2.50 GB");
  XCTAssertEqual(humanReadableBytes(11541267456), "10.75 GB");
}

- (void)test_humanReadableBytes_edge_cases {
  // Test very large values
  XCTAssertEqual(humanReadableBytes(1099511627776), "1024.00 GB");
}

@end
