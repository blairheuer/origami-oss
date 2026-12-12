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

#include <memory>
#include <string>
#include <utility>

#import <XCTest/XCTest.h>

#include <diamond/jsiconsole/IJSLogger.h>
#include <hermes/hermes.h>

using namespace facebook::jsi;
using namespace facebook::hermes;
using namespace diamond::js;

class TestLogger final : public IJSLogger {
 public:
  void log(const std::string& message) override;
  std::string getConsoleOutput() const;

 private:
  std::string consoleOutput_;
};

void TestLogger::log(const std::string& message) {
  consoleOutput_ += message;
}

std::string TestLogger::getConsoleOutput() const {
  return consoleOutput_;
}

static std::string consoleOutputAfterExecutingScript(const char* script) {
  auto runtime = makeHermesRuntime();
  auto logger = std::make_shared<TestLogger>();
  logger->installOnRuntime(*runtime);

  runtime->evaluateJavaScript(std::make_unique<StringBuffer>(script), "");
  return logger->getConsoleOutput();
}

@interface JSIConsoleTests : XCTestCase

@end

@implementation JSIConsoleTests

- (void)testHelloWorld {
  const char* script = R"(
      console.log("Hello World!");
      )";

  auto message = consoleOutputAfterExecutingScript(script);
  XCTAssertTrue(message == "Hello World!", "output: (%s)", message.c_str());
}

- (void)testStringInterpolation {
  const char* script = R"(
      var a = 4 + 9;
      const str = 'The quick brown fox jumps over the lazy dog.';
      console.log(`Test ${a} interpolate: ${str}`);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation =
      "Test 13 interpolate: The quick brown fox jumps over the lazy dog.";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testMultipleParams {
  const char* script = R"(
      const str = 'The quick brown fox jumps over the lazy dog.';
      const words = str.split(' ');
      console.log(words[3], "hola", 6.66);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "fox hola 6.66";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testChar {
  const char* script = R"(
      const str = 'The quick brown fox jumps over the lazy dog.';
      const chars = str.split('');
      console.log(chars[8]);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "k";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testClassicArrrays {
  const char* script = R"(
      const arr = ["one", "two", "three"];
      console.log(arr);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "[one, two, three]";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testNewArrrays {
  const char* script = R"(
      const arr = new Array(1,2,3);
      console.log(arr);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "[1, 2, 3]";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testEmptyMap {
  const char* script = R"(
      const map1 = new Map();
      console.log(map1);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "{}";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testMap {
  const char* script = R"(
      const map1 = new Map();
        map1.set('a', 1);
        map1.set('b', 2);
        map1.set('c', 3);
        
        console.log(map1);
      )";
  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "{a:1, b:2, c:3} ";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testObject {
  const char* script = R"(
      let obj = {}
      obj['c'] = 'c'
      obj.d = 'd'
      obj.x = true;

      console.log(obj);
      )";
  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "{c:c, d:d, x:true}";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testFunctions {
  const char* script = R"(
      function foo() {
          return 'bar';
      }
      console.log(foo);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation =
      "[Function]"; // For all functions we just print this.
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testUndefined {
  const char* script = R"(
      var nothing;
      console.log(nothing);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "undefined";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

- (void)testNull {
  const char* script = R"(
      const nothing = null;
      console.log(nothing);
      )";

  auto output = consoleOutputAfterExecutingScript(script);
  const std::string expectation = "null";
  XCTAssertTrue(output == expectation, "output: (%s)", output.c_str());
}

@end
