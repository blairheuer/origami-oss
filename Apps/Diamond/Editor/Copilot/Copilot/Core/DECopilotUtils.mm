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

#import "DECopilotUtils.h"

NSString *_Nullable DECopilotParseOrigamiJSFromResponse(NSString *const response)
{
  // Our JS code may be wrapped in a code block (```) so we need to strip these lines
  // and any text before/after as sometimes the LLM can include extra text
  NSScanner *const scanner = [NSScanner scannerWithString:response];
  [scanner scanUpToString:@"```" intoString:nil]; // We discard everything before this
  // Discard the line containing ```
  [scanner scanUpToCharactersFromSet:NSCharacterSet.newlineCharacterSet intoString:nil];
  NSString *strippedJS = nil;
  // This won't include the ``` just scans up to it, so this is all we need to get the entire JS
  [scanner scanUpToString:@"```" intoString:&strippedJS];
  return strippedJS;
}

NSString *_Nullable DECopilotParseTitleFromOrigamiJSResponse(NSString *const response)
{
  if (response.length == 0) {
    return nil;
  }
  // The LLM typically outputs a "// Title" comment after the closing code fence.
  // Look for the last "// " style comment in the response text after the code block.
  NSRange closingFence = [response rangeOfString:@"```" options:NSBackwardsSearch];
  NSString *postamble = nil;
  if (closingFence.location != NSNotFound && closingFence.location + closingFence.length < response.length) {
    postamble = [response substringFromIndex:closingFence.location + closingFence.length];
  }
  // Try to find "// Title" in the postamble first
  if (postamble.length > 0) {
    NSRange commentRange = [postamble rangeOfString:@"// "];
    if (commentRange.location != NSNotFound) {
      NSString *titleCandidate = [[postamble substringFromIndex:commentRange.location + commentRange.length]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
      if (titleCandidate.length > 0 && titleCandidate.length <= 50) {
        return titleCandidate;
      }
    }
  }
  // Fallback: check the last line of code inside the fences for a "// Title" comment
  NSRange openingFence = [response rangeOfString:@"```"];
  if (openingFence.location != NSNotFound && closingFence.location != NSNotFound &&
      closingFence.location > openingFence.location) {
    NSString *codeBlock =
      [response substringWithRange:NSMakeRange(openingFence.location, closingFence.location - openingFence.location)];
    // Find the last "// " comment that is on its own line (just a title comment)
    NSArray<NSString *> *lines = [codeBlock componentsSeparatedByString:@"\n"];
    for (NSInteger i = static_cast<NSInteger>(lines.count) - 1; i >= 0; i--) {
      NSString *line = [lines[i] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
      if (line.length == 0) {
        continue;
      }
      if ([line hasPrefix:@"// "] && line.length <= 53) {
        NSString *titleCandidate =
          [[line substringFromIndex:3] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (titleCandidate.length > 0) {
          return titleCandidate;
        }
      }
      break;
    }
  }
  return nil;
}
