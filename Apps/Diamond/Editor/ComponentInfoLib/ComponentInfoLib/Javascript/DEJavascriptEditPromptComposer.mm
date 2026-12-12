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

#import "DEJavascriptEditPromptComposer.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEJavascriptEditPromptComposer

+ (NSString *)composeEditPromptWithEditInstructions:(NSString *)editPrompt
                                          currentJS:(NSString *)currentJS
                                       systemPrompt:(nullable NSString *)systemPrompt
{
  NSMutableString *composed = [NSMutableString string];
  [composed appendString:@"Make the following edits:\n\n"];
  [composed appendString:editPrompt];
  [composed appendString:@"\n\nto this javascript you created:\n```\n"];
  [composed appendString:currentJS];
  [composed appendString:@"\n```\n"];
  if (systemPrompt.length > 0) {
    [composed appendString:@"These were the original instructions. They explain the structure needed.\n\n"];
    [composed appendString:systemPrompt];
  }
  return [composed copy];
}

@end

NS_ASSUME_NONNULL_END
