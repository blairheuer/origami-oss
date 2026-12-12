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

#import "DECodeEditorRegexSyntaxTokenGenerator.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation DECodeEditorRegexSyntaxTokenGenerator {
  std::vector<DECodeEditorSyntaxTokenSemanticType> _semanticTypes;
  NSRegularExpression *_regex;
}

- (instancetype)initWithRegex:(NSString *)regex
                semanticTypes:(std::vector<DECodeEditorSyntaxTokenSemanticType>)semanticTypes
{
  return [self initWithRegex:regex semanticTypes:semanticTypes options:0];
}

- (instancetype)initWithRegex:(NSString *)regexString
                semanticTypes:(std::vector<DECodeEditorSyntaxTokenSemanticType>)semanticTypes
                      options:(NSRegularExpressionOptions)options
{
  self = [super init];
  if (!self) {
    return nil;
  }
  NSError *regexError = nil;
  NSRegularExpression *const regex = [[NSRegularExpression alloc] initWithPattern:regexString
                                                                          options:options
                                                                            error:&regexError];
  if (!regex || regexError) {
    DEReportMustFix(@"Invalid regular expression: %@", regexError.localizedDescription);
    return nil;
  }
  _regex = regex;
  _semanticTypes = std::move(semanticTypes);
  return self;
}

- (std::vector<DECodeEditorSyntaxToken>)generateTokensFromText:(NSString *)text
{
  std::vector<DECodeEditorSyntaxToken> tokens = {};
  NSArray<NSTextCheckingResult *> *const matches = [_regex matchesInString:text
                                                                   options:0
                                                                     range:NSMakeRange(0, text.length)];
  for (NSTextCheckingResult *match in matches) {
    tokens.emplace_back(DECodeEditorSyntaxToken {match.range, _semanticTypes});
  }
  return tokens;
}

@end
