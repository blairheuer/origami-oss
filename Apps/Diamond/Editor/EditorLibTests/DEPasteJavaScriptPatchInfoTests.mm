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

#import <EditorLib/DEPasteJavaScriptPatchInfo.h>

// A representative Origami JS patch, matching the shape of the default script
// template (`return patch;` flavor).
static NSString *const kDESampleJSPatchReturn = @"var patch = new Patch();\n"
                                                @"patch.alwaysNeedsToEvaluate = false;\n"
                                                @"patch.inputs = [ new PatchInput(\"Input\", types.NUMBER, 0) ];\n"
                                                @"patch.outputs = [ new PatchOutput(\"Output\", types.NUMBER) ];\n"
                                                @"patch.evaluate = function() {\n"
                                                @"  patch.outputs[0].value = patch.inputs[0].value;\n"
                                                @"}\n"
                                                @"return patch;\n";

// The `export default patch;` flavor Origami emits for saved compositions.
static NSString *const kDESampleJSPatchExportDefault =
  @"import { Patch, PatchInput, PatchOutput } from 'core';\n"
  @"import types from 'types';\n"
  @"var patch = new Patch();\n"
  @"patch.inputs = [ new PatchInput(\"Input\", types.NUMBER, 0) ];\n"
  @"patch.outputs = [ new PatchOutput(\"Output\", types.NUMBER) ];\n"
  @"patch.evaluate = function() {};\n"
  @"export default patch;\n";

@interface DEPasteJavaScriptPatchInfoTests : XCTestCase
@end

@implementation DEPasteJavaScriptPatchInfoTests

#pragma mark - stringLooksLikeOrigamiJSPatch: (positives)

- (void)testHeuristic_DefaultTemplateReturnFlavor_Matches
{
  XCTAssertTrue([DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:kDESampleJSPatchReturn]);
}

- (void)testHeuristic_ExportDefaultFlavor_Matches
{
  XCTAssertTrue([DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:kDESampleJSPatchExportDefault]);
}

#pragma mark - stringLooksLikeOrigamiJSPatch: (negatives)

- (void)testHeuristic_Nil_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:nil]);
}

- (void)testHeuristic_Empty_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:@""]);
}

- (void)testHeuristic_PlainProse_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo
    stringLooksLikeOrigamiJSPatch:@"Just some text a designer happened to copy into the graph."]);
}

- (void)testHeuristic_GenericJavaScript_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo
    stringLooksLikeOrigamiJSPatch:@"function add(a, b) { return a + b; }\nconst x = add(1, 2);"]);
}

- (void)testHeuristic_PasteboardJSON_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo
    stringLooksLikeOrigamiJSPatch:@"{\"format\":\"origami-pasteboard-json\",\"patches\":[]}"]);
}

- (void)testHeuristic_SemaphoreJSON_DoesNotMatch
{
  XCTAssertFalse(
    [DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:@"{\"version\":1,\"layers\":[],\"images\":[]}"]);
}

- (void)testHeuristic_PatchConstructorWithoutPortsOrBehavior_DoesNotMatch
{
  // Mentions the constructor but declares no ports/behavior and never returns it.
  XCTAssertFalse(
    [DEPasteJavaScriptPatchInfo stringLooksLikeOrigamiJSPatch:@"var patch = new Patch(); doSomethingElse();"]);
}

- (void)testHeuristic_PortsDeclaredButNeverReturned_DoesNotMatch
{
  XCTAssertFalse([DEPasteJavaScriptPatchInfo
    stringLooksLikeOrigamiJSPatch:
      @"var patch = new Patch();\npatch.inputs = [ new PatchInput(\"a\", types.NUMBER, 0) ];"]);
}

#pragma mark - Pasteboard integration

- (void)testPasteboard_JSPatchString_ProducesInfoWithScript
{
  NSPasteboard *pb = [NSPasteboard pasteboardWithUniqueName];
  [pb clearContents];
  [pb setString:kDESampleJSPatchReturn forType:NSPasteboardTypeString];

  XCTAssertTrue([DEPasteJavaScriptPatchInfo pasteboardContainsUsableData:pb]);

  DEPasteJavaScriptPatchInfo *info = [DEPasteJavaScriptPatchInfo pasteInfoFromPasteboard:pb];
  XCTAssertNotNil(info);
  XCTAssertEqualObjects(info.script, kDESampleJSPatchReturn);

  [pb releaseGlobally];
}

- (void)testPasteboard_PlainText_ProducesNoInfo
{
  NSPasteboard *pb = [NSPasteboard pasteboardWithUniqueName];
  [pb clearContents];
  [pb setString:@"not a patch" forType:NSPasteboardTypeString];

  XCTAssertFalse([DEPasteJavaScriptPatchInfo pasteboardContainsUsableData:pb]);
  XCTAssertNil([DEPasteJavaScriptPatchInfo pasteInfoFromPasteboard:pb]);

  [pb releaseGlobally];
}

@end
