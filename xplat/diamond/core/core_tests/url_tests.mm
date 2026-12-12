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

#import <diamond/core/url.h>

using namespace diamond;

@interface URLTests : XCTestCase

@end

@implementation URLTests

- (void)testURLValid {
  const std::string fburl = "https://www.facebook.com";
  const auto url = url::fromString(fburl);
  XCTAssertTrue(url.has_value());
  XCTAssertTrue(url->string() == fburl);
}

- (void)testURLNotValid {
  const auto url = url::fromString("hello world");
  XCTAssertFalse(url.has_value());
}

- (void)testFileURL {
  const auto url = url::fileWithPath("/Users/user/nada.txt");
  XCTAssertTrue(url.has_value());
  XCTAssertTrue(url->isFileURL());
  XCTAssertTrue(url->string() == "file:///Users/user/nada.txt");
}

- (void)testFileSchemaURL {
  const auto url = url::fileWithPath(
      "file:///Users/user/folder name@Meta with #$%Characters/file 1.txt");
  XCTAssertTrue(url.has_value());
  XCTAssertTrue(url->isFileURL());
  XCTAssertTrue([url->nsurl() isFileURL]);
  XCTAssertEqual(url->fileName(), "file 1.txt");
  XCTAssertEqual(url->fileExtension(), ".txt");
}

- (void)testURLParams {
  const auto url = url::fromString(
      "https://www.facebook.com:8080/home/index.html?param=1&other=55");
  XCTAssertTrue(url.has_value());
  XCTAssertEqual(url->scheme(), "https");
  XCTAssertEqual(url->host(), "www.facebook.com");
  XCTAssertEqual(url->path(), "/home/index.html");
  XCTAssertEqual(url->port(), 8080);
  XCTAssertEqual(url->query(), "param=1&other=55");
  XCTAssertFalse(url->isFileURL());
  XCTAssertFalse([url->nsurl() isFileURL]);
}

- (void)testEqualURLs {
  const auto url1 = url::fileWithPath("/Users/user/nada.txt");
  XCTAssertTrue(url1.has_value());
  const auto url2 = url::fromString("file:///Users/user/nada.txt");
  XCTAssertTrue(url2.has_value());
  XCTAssertTrue(*url1 == *url2);
}

- (void)testSchemeIsHttpLike {
  {
    const auto httpUrl = url::fromString("http://www.facebook.com");
    XCTAssertTrue(httpUrl.has_value());
    XCTAssertTrue(httpUrl->schemeIsHttpLike());
  }
  {
    const auto httpsUrl = url::fromString("https://www.facebook.com");
    XCTAssertTrue(httpsUrl.has_value());
    XCTAssertTrue(httpsUrl->schemeIsHttpLike());
  }
  {
    const auto ftpUrl = url::fromString("ftp://www.facebook.com");
    XCTAssertTrue(ftpUrl.has_value());
    XCTAssertFalse(ftpUrl->schemeIsHttpLike());
  }
  {
    const auto fileURL = url::fileWithPath("/Users/user/nada.txt");
    XCTAssertTrue(fileURL.has_value());
    XCTAssertFalse(fileURL->schemeIsHttpLike());
  }
}

@end
