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

#include "../Engine/builtins/StructurePathPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface StructurePathTest : BuiltinTest
@end

@implementation StructurePathTest

- (Builtin)builtin {
  return Builtin::STRUCTURE_PATH;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<StructurePathPatch>();
}

- (void)setInitialPatch {
  // These tests all assume they are on the Unstructured variant, so find that
  // one.
  if (PatchPrototype* const patchPrototoype = self.patchPrototype) {
    for (const auto& patch : patchPrototoype->patches()) {
      if (patch.outputs[0].typeInfo.type == Type::UNSTRUCTURED) {
        [self setPatch:patch];
        return;
      }
    }
  }
}

static Unstructured::Map baseJSON() {
  Unstructured::Map json;
  Unstructured::Map store;
  Unstructured::Array books;
  Unstructured::Map bike;
  Unstructured::Map index;
  Unstructured::Map i1;

  bike.emplace("color", "red");
  bike.emplace("price", Unstructured(19.95));

  for (Integer i = 1; i < 5; i++) {
    Unstructured::Map book;
    std::string title("title" + std::to_string(i));
    std::string author("author" + std::to_string(i));
    book.emplace("title", title);
    book.emplace("author", author);
    book.emplace("price", Unstructured(i));
    books.emplace_back(book);
  }

  store.emplace("book", books);
  store.emplace("bike", bike);

  Unstructured::Map i1_1;
  Unstructured::Map i1_1_1;
  i1_1_1.emplace("title", "first.1.1");

  Unstructured::Map i1_1_2;
  i1_1_2.emplace("title", "first.1.2");

  i1_1.emplace("1.1.1", i1_1_1);
  i1_1.emplace("1.1.2", i1_1_2);

  Unstructured::Map i1_2;
  i1_2.emplace("title", "second");

  i1.emplace("1.1", i1_1);
  i1.emplace("1.2", i1_2);

  index.emplace("1", i1);

  json.emplace("store", store);
  json.emplace("index", index);
  return json;
}

- (void)testConformsToBaseJSON:(Unstructured)testJSON {
  XCTAssertEqual(testJSON.type(), Unstructured::Type::MAP);
  Unstructured::Map json = testJSON.asMap();
  Unstructured::Map store = json.at("store").asMap();
  Unstructured::Map bike = store.at("bike").asMap();

  XCTAssertEqual("red", std::string(Value(bike.at("color"))));
  XCTAssertEqual(19.95, Float(Value(bike.at("price"))));

  [self testAllBooks:store.at("book")];

  XCTAssertEqual(
      "first.1.1",
      std::string(Value(json.at("index")
                            .asMap()
                            .at("1")
                            .asMap()
                            .at("1.1")
                            .asMap()
                            .at("1.1.1")
                            .asMap()
                            .at("title"))));
  XCTAssertEqual(
      "first.1.2",
      std::string(Value(json.at("index")
                            .asMap()
                            .at("1")
                            .asMap()
                            .at("1.1")
                            .asMap()
                            .at("1.1.2")
                            .asMap()
                            .at("title"))));
  XCTAssertEqual(
      "second",
      std::string(
          Value(json.at("index").asMap().at("1").asMap().at("1.2").asMap().at(
              "title"))));
}

- (void)testAllBooks:(Unstructured)testBooks {
  XCTAssertEqual(testBooks.type(), Unstructured::Type::ARRAY);
  Unstructured::Array books = testBooks.asArray();
  for (int i = 1; i < 5; i++) {
    Unstructured::Map book = (books[i - 1]).asMap();
    std::string title("title" + std::to_string(i));
    std::string author("author" + std::to_string(i));
    XCTAssertTrue(title == std::string(Value(book["title"])));
    XCTAssertTrue(author == std::string(Value(book["author"])));
    XCTAssertTrue(i == Integer(Value(book["price"])));
  }
}

- (void)testNoPathShouldReturnInputJSON {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("") forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testConformsToBaseJSON:uu.unstructured];
}

- (void)testEmptyWildCardShouldReturnInputJSON {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("*") forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testConformsToBaseJSON:uu.unstructured];
}

- (void)testEmptyRecursiveOperatorShouldReturnInputJSON {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("..") forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testConformsToBaseJSON:uu.unstructured];
}

- (void)testIndexPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book.0.title")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  std::string outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  std::string expectedValue = "title1";
  XCTAssertEqual(expectedValue, outputValue);
}

- (void)testIndexOutOfBoundsPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book.10")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  XCTAssertTrue(uu.unstructured.asArray().empty());
}

- (void)testNonExistentKeyPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book.0.category")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  XCTAssertEqual(uu.unstructured.asString(), "null");
}

- (void)testAllBooksRegularPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testAllBooks:uu.unstructured];
}

- (void)testAllBooksWildcardPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book.*")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testAllBooks:uu.unstructured];
}

- (void)testAllBooksRecursivePathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("..book")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  [self testAllBooks:uu.unstructured.asArray()[0]];
}

- (void)testRecursivePricePathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("..price")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  XCTAssertEqual(uu.unstructured.type(), Unstructured::Type::ARRAY);
  Unstructured::Array priceArray = uu.unstructured.asArray();

  // Should have all 4 books + the bike price
  XCTAssertEqual(5, priceArray.size());

  for (int i = 0; i < 5; i++) {
    Float price = priceArray[i].asFloat();
    if (0 == i) {
      XCTAssertEqual(19.95, price);
    } else {
      XCTAssertEqual(i, price);
    }
  }
}

- (void)testWildcardPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("store.book.*.title")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();
  XCTAssertEqual(uu.unstructured.type(), Unstructured::Type::ARRAY);
  Unstructured::Array titleArray = uu.unstructured.asArray();
  XCTAssertEqual(4, titleArray.size());

  for (int i = 1; i < 5; i++) {
    std::string title = titleArray[i - 1].asString();
    std::string expectedTitle("title" + std::to_string(i));
    XCTAssertEqual(expectedTitle, title);
  }
}

- (void)testNumberAsKeyPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("index.\"1\"")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  const Value& outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];
  const auto uu = outputValue.asUnstructuredRefOrCopy();

  XCTAssertEqual(uu.unstructured.type(), Unstructured::Type::MAP);
  Unstructured::Map indexOne = uu.unstructured.asMap();
  XCTAssertEqual(
      "first.1.1",
      std::string(
          Value(indexOne.at("1.1").asMap().at("1.1.1").asMap().at("title"))));
  XCTAssertEqual(
      "first.1.2",
      std::string(
          Value(indexOne.at("1.1").asMap().at("1.1.2").asMap().at("title"))));
  XCTAssertEqual(
      "second", std::string(Value(indexOne.at("1.2").asMap().at("title"))));
}

- (void)testEscapeDelimiterPathTest {
  [self setInputValue:Value(baseJSON())
           forPortTag:StructurePathPatch::Ports::INPUT];
  [self setInputValue:Value("index.\"1\".\"1.1\".\"1.1.1\".title")
           forPortTag:StructurePathPatch::Ports::PATH];

  [self evaluate];

  std::string outputValue =
      [self getOutputValueForPortTag:StructurePathPatch::Ports::RESULT];

  std::string expectedValue = "first.1.1";
  XCTAssertEqual(expectedValue, outputValue);
}

@end
