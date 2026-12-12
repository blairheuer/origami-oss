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

#import "DEScriptTemplate.h"

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEScriptTemplate

static NSString *javaScriptTemplate()
{
  /* clang-format off */
  return
@R"(//==============================================================================
// Welcome to scripting in Origami! Helpful links:
//
// Scripting Basics - https://origami.design/documentation/concepts/scriptingbasics
// Scripting API - https://origami.design/documentation/concepts/scriptingapi
//
//==============================================================================


// Define your patch

var patch = new Patch();

// Patches are always being evaluated when inputs change of values. If you need your patch to run every frame set this to true
// Setting this to true makes scripts very inefficient and should be avoided at all cost.
patch.alwaysNeedsToEvaluate = false;

// Set Inputs and Outputs.
patch.inputs = [
  new PatchInput("Input", types.NUMBER, 0),
];

patch.outputs = [
  new PatchOutput("Output", types.NUMBER),
];

// Add your logic in this function.
patch.evaluate = function() {
  patch.outputs[0].value = patch.inputs[0].value;
}

return patch;)";
  /* clang-format on */
}

+ (nullable NSURL *)scriptFileURL
{
  NSURL *temporaryDirectoryURL = [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];

  NSString *temporaryFilename = [NSString stringWithFormat:@"%@.js", [[NSUUID UUID] UUIDString]];
  NSURL *temporaryFileURL = [temporaryDirectoryURL URLByAppendingPathComponent:temporaryFilename];
  if (nil == temporaryFileURL) {
    DEReportWarning(@"Unable to create the URL");
    return nil;
  }

  NSData *data = [javaScriptTemplate() dataUsingEncoding:NSUTF8StringEncoding];

  NSError *error = nil;
  const BOOL success = [data writeToURL:temporaryFileURL options:NSDataWritingAtomic error:&error];

  if (!success) {
    DEReportWarning(@"Unable to write script file: %@", error);
    return nil;
  }

  return temporaryFileURL;
}

@end

NS_ASSUME_NONNULL_END
