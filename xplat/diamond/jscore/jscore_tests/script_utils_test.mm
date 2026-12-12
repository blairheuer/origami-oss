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

#include <string>
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/jscore/script_utils.h>

using namespace diamond::js;

@interface ScriptUtilsTests : XCTestCase

@end

@implementation ScriptUtilsTests

- (void)testBasicScript {
  const char* script = R"(
  import {Patch, PatchInput, PatchOutput} from 'core';
  import types from 'types'

  var patch = new Patch();
  patch.inputs = [
    new PatchInput("ONE", types.STRING, ""),
  ];

  patch.outputs = [
    new PatchOutput("", types.STRING, false),
  ];

  patch.evaluate = function() {
    patch.outputs[0].value = patch.inputs[0].value;
  }

  export
  default
  patch;)";

  std::string expected = R"(var patch = new Patch();
  patch.inputs = [
    new PatchInput("ONE", types.STRING, ""),
  ];

  patch.outputs = [
    new PatchOutput("", types.STRING, false),
  ];

  patch.evaluate = function() {
    patch.outputs[0].value = patch.inputs[0].value;
  }

  return patch;)";

  std::string err;
  auto prepared = prepareScript(script, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(
      prepared,
      expected,
      "prepared (%s)\n expected:(%s)",
      prepared.c_str(),
      expected.c_str());
}

- (void)testNoChanges {
  std::string script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput("ONE", types.STRING, ""),
  ];

  patch.outputs = [
    new PatchOutput("", types.STRING, false),
  ];

  patch.evaluate = function() {
    patch.outputs[0].value = patch.inputs[0].value;
  }

  return patch;
)";

  std::string err;
  auto prepared = prepareScript(script, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(prepared, script);
}

@end
