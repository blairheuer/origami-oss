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

#include <diamond/foundation/unstructured.h>
#include <diamond/network/NetworkUtils.h>
#include <folly/container/F14Map.h>

using namespace diamond::network;
using diamond::engine::Unstructured;

@interface NetworkUtilsTests : XCTestCase
@end

@implementation NetworkUtilsTests

#pragma mark - Content Types

- (void)testContentTypeForFileExtension {
  // Confirm various known files result in expected content types.
  XCTAssertEqual(contentTypeForFileExtension("png"), "image/png");
  XCTAssertEqual(contentTypeForFileExtension("jpg"), "image/jpeg");
  XCTAssertEqual(contentTypeForFileExtension("jpeg"), "image/jpeg");
  XCTAssertEqual(contentTypeForFileExtension("gif"), "image/gif");
  XCTAssertEqual(contentTypeForFileExtension("webp"), "image/webp");
  XCTAssertEqual(contentTypeForFileExtension("hdr"), "image/vnd.radiance");
  XCTAssertEqual(contentTypeForFileExtension("exr"), "image/exr");
  XCTAssertEqual(contentTypeForFileExtension("tiff"), "image/tiff");
  XCTAssertEqual(contentTypeForFileExtension("mp3"), "audio/mpeg");
  XCTAssertEqual(contentTypeForFileExtension("m4a"), "audio/x-m4a");
  XCTAssertEqual(contentTypeForFileExtension("aiff"), "audio/aiff");
  XCTAssertEqual(contentTypeForFileExtension("wav"), "audio/vnd.wave");
  XCTAssertEqual(contentTypeForFileExtension("mov"), "video/quicktime");
  XCTAssertEqual(contentTypeForFileExtension("m4v"), "video/x-m4v");
  XCTAssertEqual(contentTypeForFileExtension("js"), "text/javascript");
  XCTAssertEqual(contentTypeForFileExtension("json"), "application/json");
  XCTAssertEqual(contentTypeForFileExtension("txt"), "text/plain");
  XCTAssertEqual(contentTypeForFileExtension("dae"), "model/vnd.collada+xml");
  XCTAssertEqual(contentTypeForFileExtension("usdz"), "model/vnd.usdz+zip");

  // Custom file types
  XCTAssertEqual(contentTypeForFileExtension("kf"), "image/x.fb.keyframes");
  XCTAssertEqual(
      contentTypeForFileExtension("lottie"), "application/zip+lottie");

  // Not a file type at all
  XCTAssertEqual(
      contentTypeForFileExtension("thisisnotafileextension"),
      "application/octet-stream");
}

- (void)testFileExtensionForContentType {
  // Confirm various known files result in expected content types.
  XCTAssertEqual(fileExtensionForContentType("image/png"), "png");
  XCTAssertEqual(fileExtensionForContentType("image/jpeg"), "jpeg");
  XCTAssertEqual(fileExtensionForContentType("image/gif"), "gif");
  XCTAssertEqual(fileExtensionForContentType("image/webp"), "webp");
  XCTAssertEqual(fileExtensionForContentType("image/vnd.radiance"), "hdr");
  XCTAssertEqual(fileExtensionForContentType("image/exr"), "exr");
  XCTAssertEqual(fileExtensionForContentType("image/tiff"), "tiff");
  XCTAssertEqual(fileExtensionForContentType("video/quicktime"), "mov");
  XCTAssertEqual(fileExtensionForContentType("video/mpeg"), "mpg");
  XCTAssertEqual(fileExtensionForContentType("video/mp4"), "mp4");
  XCTAssertEqual(fileExtensionForContentType("audio/mpeg"), "mp3");
  XCTAssertEqual(fileExtensionForContentType("audio/mpeg3"), "mp3");
  XCTAssertEqual(fileExtensionForContentType("audio/mp4"), "mp4");
  XCTAssertEqual(fileExtensionForContentType("audio/x-wav"), "wav");
  XCTAssertEqual(fileExtensionForContentType("audio/aiff"), "aiff");
  XCTAssertEqual(fileExtensionForContentType("text/javascript"), "js");
  XCTAssertEqual(fileExtensionForContentType("application/json"), "json");
  XCTAssertEqual(fileExtensionForContentType("text/plain"), "txt");
  XCTAssertEqual(fileExtensionForContentType("model/vnd.collada+xml"), "dae");
  XCTAssertEqual(fileExtensionForContentType("model/vnd.usdz+zip"), "usdz");

  // Custom file types
  XCTAssertEqual(fileExtensionForContentType("image/x.fb.keyframes"), "kf");
  XCTAssertEqual(
      fileExtensionForContentType("application/zip+lottie"), "lottie");

  // Not a file type at all
  XCTAssertEqual(fileExtensionForContentType("thisisnotacontenttype"), "");
}

#pragma mark - Params

- (void)testQueryString_EmptyMap {
  using diamond::engine::Unstructured;

  const auto params = Unstructured::emptyMap();

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{};
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_SimpleMap {
  using diamond::engine::Unstructured;

  const auto params = Unstructured::Map{
      {{"name"}, {"Jane Doe"}},
      {{"id"}, Unstructured((diamond::engine::Integer)12345)},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"name", "Jane Doe"},
        {"id", "12345"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "id=12345&name=Jane%20Doe";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_MapWithArray {
  using diamond::engine::Unstructured;

  const auto params = Unstructured::Map{
      {{"values"},
       Unstructured::Array{
           Unstructured((diamond::engine::Integer)0),
           Unstructured((diamond::engine::Integer)1),
           Unstructured((diamond::engine::Integer)2),
       }},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"values[0]", "0"},
        {"values[1]", "1"},
        {"values[2]", "2"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "values%5b0%5d=0&values%5b1%5d=1&values%5b2%5d=2";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_ArrayWithMaps {
  using diamond::engine::Unstructured;

  // Arrays at the root should be flattened so that their maps are treated like
  // top level maps.
  const auto params = Unstructured::Array{
      Unstructured::Map{{"name", "Jane Doe"}},
      Unstructured::Map{{"id", Unstructured((diamond::engine::Integer)12345)}},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"name", "Jane Doe"},
        {"id", "12345"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "id=12345&name=Jane%20Doe";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_ArrayWithArrays {
  using diamond::engine::Unstructured;

  // Nested arrays from the root should be flattened so that their maps are
  // treated like top level maps.
  const auto params = Unstructured::Array{
      Unstructured::Map{{"name", "Jane Doe"}},
      Unstructured::Array{
          Unstructured::Map{
              {"id", Unstructured((diamond::engine::Integer)12345)}},
          Unstructured::Array{
              Unstructured::Map{{"email", "jane@example.com"}},
          },
      },
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"name", "Jane Doe"}, {"id", "12345"}, {"email", "jane@example.com"}};
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "email=jane%40example.com&id=12345&name=Jane%20Doe";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_MapWithNestedArrays {
  using diamond::engine::Unstructured;

  const auto params = Unstructured::Map{
      {{"values"},
       Unstructured::Array{
           Unstructured((diamond::engine::Integer)0),
           Unstructured((diamond::engine::Integer)1),
           Unstructured::Array{
               Unstructured((diamond::engine::Integer)2),
               Unstructured((diamond::engine::Integer)3),
               Unstructured::Array{
                   Unstructured((diamond::engine::Integer)4),
                   Unstructured((diamond::engine::Integer)5),
               },
           },
           Unstructured((diamond::engine::Integer)6),
       }},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"values[0]", "0"},
        {"values[1]", "1"},
        {"values[2][0]", "2"},
        {"values[2][1]", "3"},
        {"values[2][2][0]", "4"},
        {"values[2][2][1]", "5"},
        {"values[3]", "6"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected =
        "values%5b0%5d=0&values%5b1%5d=1&values%5b2%5d%5b0%5d=2&values%5b2%5d%5b1%5d=3&values%5b2%5d%5b2%5d%5b0%5d=4&values%5b2%5d%5b2%5d%5b1%5d=5&values%5b3%5d=6";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_MapWithNestedMaps {
  using diamond::engine::Unstructured;

  const auto params = Unstructured::Map{
      {{"people"},
       Unstructured::Map{
           {{"carol"}, Unstructured::Map{{{"name"}, {"Jane Doe"}}}},
           {{"alice"},
            Unstructured::Map{
                {{"name"}, {"Alice Smith"}},
                {{"position"}, {"Software Engineer"}},
            }},
           {{"bob"}, Unstructured::Map{{{"name"}, {"Bob Jones"}}}},
       }},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"people[alice][name]", "Alice Smith"},
        {"people[alice][position]", "Software Engineer"},
        {"people[bob][name]", "Bob Jones"},
        {"people[carol][name]", "Jane Doe"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected =
        "people=%7b%22alice%22%3a%7b%22name%22%3a%22Alice%20Smith%22%2c%22position%22%3a%22Software%20Engineer%22%7d%2c%22bob%22%3a%7b%22name%22%3a%22Bob%20Jones%22%7d%2c%22carol%22%3a%7b%22name%22%3a%22Jane%20Doe%22%7d%7d";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_TrimmingKeysAndValues {
  using diamond::engine::Unstructured;

  // All leading and trailing whitespace should be trimmed from keys and values.
  const auto params = Unstructured::Map{
      {{"  ltrim-spaces"}, {"  ltrim-spaces"}},
      {{"rtrim-spaces  "}, {"rtrim-spaces  "}},
      {{"  trim-spaces  "}, {"  trim-spaces  "}},
      {{"\n\nltrim-newline"}, {"\n\nltrim-newline"}},
      {{"rtrim-newline\n\n"}, {"rtrim-newline\n\n"}},
      {{"\n\ntrim-newline\n\n"}, {"\n\ntrim-newline\n\n"}},
      {{"\r\rltrim-cr"}, {"\r\rltrim-cr"}},
      {{"rtrim-cr\r\r"}, {"rtrim-cr\r\r"}},
      {{"\r\rtrim-cr\r\r"}, {"\r\rtrim-cr\r\r"}},
      {{" \n\rltrim-all"}, {" \n\rltrim-all"}},
      {{"rtrim-all \n\r"}, {"rtrim-all \n\r"}},
      {{" \n\rtrim-all \n\r"}, {"\r\rtrim-all \n\r"}},
  };

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{
        {"ltrim-spaces", "ltrim-spaces"},
        {"rtrim-spaces", "rtrim-spaces"},
        {"trim-spaces", "trim-spaces"},
        {"ltrim-newline", "ltrim-newline"},
        {"rtrim-newline", "rtrim-newline"},
        {"trim-newline", "trim-newline"},
        {"ltrim-cr", "ltrim-cr"},
        {"rtrim-cr", "rtrim-cr"},
        {"trim-cr", "trim-cr"},
        {"ltrim-all", "ltrim-all"},
        {"rtrim-all", "rtrim-all"},
        {"trim-all", "trim-all"},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected =
        "ltrim-all=ltrim-all&ltrim-cr=ltrim-cr&ltrim-newline=ltrim-newline&ltrim-spaces=ltrim-spaces&rtrim-all=rtrim-all&rtrim-cr=rtrim-cr&rtrim-newline=rtrim-newline&rtrim-spaces=rtrim-spaces&trim-all=trim-all&trim-cr=trim-cr&trim-newline=trim-newline&trim-spaces=trim-spaces";
    XCTAssertEqual(actual, expected);
  }
}

- (void)testQueryString_ScalarValue {
  using diamond::engine::Unstructured;

  // Scalar parameter should be ignored and both should be empty.
  const auto params = Unstructured("hello");

  {
    const auto actual = flattenQueryStringParams(params);
    const auto expected = std::map<std::string, std::string>{};
    XCTAssertEqual(actual, expected);
  }

  {
    const auto actual = asQueryString(params);
    const auto expected = "";
    XCTAssertEqual(actual, expected);
  }
}

#pragma mark - Graph

- (void)testIsFacebookGraphURLString {
  XCTAssertTrue(isFacebookGraphURLString("https://graph.facebook.com/"));
  XCTAssertFalse(isFacebookGraphURLString("https://example.com/foo/bar"));
  XCTAssertFalse(isFacebookGraphURLString("https://www.facebook.com/"));
}

static const std::string kTestKey1 = "testKey1";
static const std::string kTestValue1 = "testValue1";
static const std::string kTestKey2 = "testKey2";
static const std::string kTestValue2 = "testValue2";
static const std::string kTestKey3 = "testKey3";

- (void)testAdjustNetworkRequestParams_EmptyMap {
  // Adds to an empty map.
  const Unstructured params = Unstructured::Map{};

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{{kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.addParam(kTestKey2, kTestValue2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, kTestValue2}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{{kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedMap_WithOther {
  // Adds to a populated map.
  const Unstructured params = Unstructured::Map{
      {"hello", "world"},
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{"hello", "world"}, {kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.addParam(kTestKey2, kTestValue2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"}, {kTestKey1, kTestValue1}, {kTestKey2, kTestValue2}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam("hello");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{"hello", "world"}, {kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam("hello");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{{kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedMap_WithKeys {
  // Adds to a populated map.
  const Unstructured params = Unstructured::Map{
      {kTestKey1, kTestValue1},
      {kTestKey2, ""},
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, "other value"}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.addParam(kTestKey2, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {kTestKey1, "other value"}, {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{{kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }
  {
    // Add one key without overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key without overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, kTestValue1}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{kTestKey1, "other value"}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{{kTestKey1, "other value"}};
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedMap_WithKeysAndOther {
  // Adds to a populated map.
  const Unstructured params = Unstructured::Map{
      {"hello", "world"},
      {kTestKey1, kTestValue1},
      {kTestKey2, ""},
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"}, {kTestKey1, "other value"}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"},
        {kTestKey1, kTestValue1},
        {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"},
        {kTestKey1, kTestValue1},
        {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"},
        {kTestKey1, kTestValue1},
        {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.addParam(kTestKey2, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"},
        {kTestKey1, "other value"},
        {kTestKey2, "other value"}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{"hello", "world"}, {kTestKey1, kTestValue1}};
    XCTAssertEqual(actual, expected);
  }
  {
    // Add one key without overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"}, {kTestKey1, kTestValue1}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key without overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"}, {kTestKey1, kTestValue1}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Map{
        {"hello", "world"}, {kTestKey1, "other value"}, {kTestKey2, ""}};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected =
        Unstructured::Map{{"hello", "world"}, {kTestKey1, "other value"}};
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_EmptyArray {
  // Adds to an empty array.
  const Unstructured params = Unstructured::Array{};

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.addParam(kTestKey2, kTestValue2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey2, kTestValue2}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    const Unstructured reverseExpected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, kTestValue2}},
    };
    XCTAssertTrue(actual == expected || actual == reverseExpected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{};
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedArray_WithOther {
  // Adds to a populated array.
  const Unstructured params = Unstructured::Array{
      "hello world",
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        "hello world",
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        "hello world",
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.addParam(kTestKey2, kTestValue2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        "hello world",
        Unstructured::Map{{kTestKey2, kTestValue2}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    const Unstructured reverseExpected = Unstructured::Array{
        "hello world",
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, kTestValue2}},
    };
    XCTAssertTrue(actual == expected || actual == reverseExpected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        "hello world",
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        "hello world",
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedArray_WithKeys {
  // Adds to a populated map.
  const Unstructured params = Unstructured::Array{
      Unstructured::Map{{kTestKey1, kTestValue1}},
      Unstructured::Map{{kTestKey2, ""}},
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.addParam(kTestKey2, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }
  {
    // Add one key without overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key without overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{kTestKey1, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_PopulatedArray_WithKeysAndOther {
  // Adds to a populated map.
  const Unstructured params = Unstructured::Array{
      Unstructured::Map{{"hello", "world"}},
      Unstructured::Map{{kTestKey1, kTestValue1}},
      Unstructured::Map{{kTestKey2, ""}},
  };

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for non-empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key for empty value with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys without overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.addParam(kTestKey2, "other value");

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys with overwrite
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.addParam(kTestKey2, "other value", true);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }
  {
    // Add one key without overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key without overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value");
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, kTestValue1}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, "other value"}},
        Unstructured::Map{{kTestKey2, ""}},
    };
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key with overwrite and remove another existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, "other value", true);
    adjustments.removeParam(kTestKey2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = Unstructured::Array{
        Unstructured::Map{{"hello", "world"}},
        Unstructured::Map{{kTestKey1, "other value"}},
    };
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAdjustNetworkRequestParams_ScalarValue {
  // Does not modify a scalar value.
  const Unstructured params = "hello world";

  {
    // No-op
    NetworkRequestParamAdjustments adjustments = {};

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add two keys
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.addParam(kTestKey2, kTestValue2);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Remove non-existent key
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }

  {
    // Add one key and remove another
    NetworkRequestParamAdjustments adjustments = {};
    adjustments.addParam(kTestKey1, kTestValue1);
    adjustments.removeParam(kTestKey3);

    const Unstructured actual = adjustNetworkRequestParams(params, adjustments);
    const Unstructured expected = params;
    XCTAssertEqual(actual, expected);
  }
}

- (void)testAddNetworkRequestParamsFromURLString {
  // No query, before empty map, after unchanged.
  std::string networkRequestString = "https://graph.facebook.com/";
  Unstructured paramsBefore = Unstructured::Map{};
  Unstructured paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  Unstructured paramsExpected = paramsBefore;
  XCTAssertEqual(paramsExpected, paramsAfter);

  // No query, before populated map, after unchanged.
  paramsBefore = Unstructured::Map{{"foo", "bar"}};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = paramsBefore;
  XCTAssertEqual(paramsExpected, paramsAfter);

  // No query, before empty array, after unchanged.
  paramsBefore = Unstructured::Array{};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = paramsBefore;
  XCTAssertEqual(paramsExpected, paramsAfter);

  // No query, before populated array, after unchanged.
  paramsBefore = Unstructured::Array{Unstructured::Map{{"foo", "bar"}}};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = paramsBefore;
  XCTAssertEqual(paramsExpected, paramsAfter);

  // No query, before string (not really valid), after unchanged.
  paramsBefore = Unstructured("hello");
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = paramsBefore;
  XCTAssertEqual(paramsExpected, paramsAfter);

  // Query, before empty map, after with query params.
  networkRequestString = "https://graph.facebook.com/?hello=world";
  paramsBefore = Unstructured::Map{};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = Unstructured::Map{{"hello", "world"}};
  XCTAssertEqual(paramsExpected, paramsAfter);

  // Query, before populated map, after with before and query params.
  paramsBefore = Unstructured::Map{{"foo", "bar"}};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = Unstructured::Map{{"foo", "bar"}, {"hello", "world"}};
  XCTAssertEqual(paramsExpected, paramsAfter);

  // Query, before empty array, after with map of query params.
  paramsBefore = Unstructured::Array{};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = Unstructured::Array{Unstructured::Map{{"hello", "world"}}};
  XCTAssertEqual(paramsExpected, paramsAfter);

  // Query, before populated array, after with map of query params appended.
  paramsBefore = Unstructured::Array{Unstructured::Map{{"foo", "bar"}}};
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = Unstructured::Array{
      Unstructured::Map{{"foo", "bar"}}, Unstructured::Map{{"hello", "world"}}};
  XCTAssertEqual(paramsExpected, paramsAfter);

  // Query, before string (not really valid), after with map of query params.
  paramsBefore = Unstructured("hello");
  paramsAfter =
      addNetworkRequestParamsFromURLString(paramsBefore, networkRequestString);
  paramsExpected = Unstructured::Map{{"hello", "world"}};
  XCTAssertEqual(paramsExpected, paramsAfter);
}

#pragma mark - Cache-Control

- (void)testCacheTimeFromResponseHeaders {
  // Helper to make this shorter in the tests below.
  std::optional<std::chrono::seconds> (^_cacheTime)(const Unstructured::Map&) =
      ^(const Unstructured::Map& map) {
        return cacheTimeFromResponseHeaders(map);
      };

  // No or empty response headers
  XCTAssertEqual(cacheTimeFromResponseHeaders(std::nullopt), std::nullopt);
  XCTAssertEqual(_cacheTime(Unstructured::emptyMap()), std::nullopt);
  XCTAssertEqual(_cacheTime({{"Cache-Control", ""}}), std::nullopt);

  // Public
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public"}}),
      std::nullopt,
      @"Public without a max-age should not cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000"}}),
      std::chrono::seconds(1000),
      @"Public with max-age should cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000"}, {"Age", "100"}}),
      std::chrono::seconds(900),
      @"Public with max-age should cache and respect age.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, s-maxage=2000"}}),
      std::nullopt,
      @"Public should ignore s-maxage and not cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000, s-maxage=2000"}}),
      std::chrono::seconds(1000),
      @"Public should ignore s-maxage, but still cache with max-age.");
  XCTAssertEqual(
      _cacheTime(
          {{"Cache-Control", "public, max-age=1000, s-maxage=2000"},
           {"Age", "100"}}),
      std::chrono::seconds(900),
      @"Public should ignore s-maxage, but still cache with max-age and respect age.");

  // Private
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private"}}),
      std::nullopt,
      @"Private without a max-age or s-maxage should not cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000"}}),
      std::chrono::seconds(1000),
      @"Private with a max-age should cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000"}, {"Age", "100"}}),
      std::chrono::seconds(900),
      @"Private with a max-age should cache and respect age.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, s-maxage=2000"}}),
      std::chrono::seconds(2000),
      @"Private with a s-maxage should cache.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, s-maxage=2000"}, {"Age", "100"}}),
      std::chrono::seconds(1900),
      @"Private with a s-maxage should cache and respect age.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000, s-maxage=2000"}}),
      std::chrono::seconds(2000),
      @"Private with a max-age and s-maxage should prefer s-maxage.");
  XCTAssertEqual(
      _cacheTime(
          {{"Cache-Control", "private, max-age=1000, s-maxage=2000"},
           {"Age", "100"}}),
      std::chrono::seconds(1900),
      @"Private with a max-age and s-maxage should prefer s-maxage and respect age.");

  // No-cache
  XCTAssertEqual(_cacheTime({{"Cache-Control", "no-cache"}}), std::nullopt);
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000, no-cache"}}),
      std::nullopt,
      @"No-cache should invalidate anything else.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000, no-cache"}}),
      std::nullopt,
      @"No-cache should invalidate anything else.");

  // No-store
  XCTAssertEqual(_cacheTime({{"Cache-Control", "no-store"}}), std::nullopt);
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000, no-store"}}),
      std::nullopt,
      @"No-store should invalidate anything else.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000, no-store"}}),
      std::nullopt,
      @"No-store should invalidate anything else.");

  // Must-understand
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "must-understand"}}), std::nullopt);
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "public, max-age=1000, must-understand"}}),
      std::nullopt,
      @"We do not handle must-understand, so should not allow caching.");
  XCTAssertEqual(
      _cacheTime({{"Cache-Control", "private, max-age=1000, must-understand"}}),
      std::nullopt,
      @"We do not handle must-understand, so should not allow caching.");
}

@end
