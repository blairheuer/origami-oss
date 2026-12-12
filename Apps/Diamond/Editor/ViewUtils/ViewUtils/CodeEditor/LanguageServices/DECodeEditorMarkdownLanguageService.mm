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

#import "DECodeEditorMarkdownLanguageService.h"

#import <ViewUtils/DECodeEditorRegexSyntaxTokenGenerator.h>

@implementation DECodeEditorMarkdownLanguageService

- (NSArray<id<DECodeEditorSyntaxTokenGenerator>> *)syntaxTokenGenerators
{
  return @[
    // H1
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"^#\\s+(.*)"
                                                   semanticTypes:{
                                                                   DECodeEditorSyntaxTokenSemanticTypeFunction,
                                                                   DECodeEditorSyntaxTokenSemanticTypeLargerFontX3,
  }
                                                         options:NSRegularExpressionAnchorsMatchLines],
    // H2
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"^##\\s+(.*)"
                                                   semanticTypes:{
                                                                   DECodeEditorSyntaxTokenSemanticTypeFunction,
                                                                   DECodeEditorSyntaxTokenSemanticTypeLargerFontX2,
  }
                                                         options:NSRegularExpressionAnchorsMatchLines],
    // H3
    [[DECodeEditorRegexSyntaxTokenGenerator alloc]
      initWithRegex:@"^###\\s+(.*)"
      semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeFunction, DECodeEditorSyntaxTokenSemanticTypeLargerFont}
            options:NSRegularExpressionAnchorsMatchLines],
    // Bold/Italic
    // TODO(Stack): We don't support font weight semantic types yet so color them
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@R"(\*\*(.*?)\*\*)"
                                                   semanticTypes:{
                                                                   DECodeEditorSyntaxTokenSemanticTypeValue,
  }],
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"__(.*?)__"
                                                   semanticTypes:{
                                                                   DECodeEditorSyntaxTokenSemanticTypeValue,
  }],
    // Block quotes
    [[DECodeEditorRegexSyntaxTokenGenerator alloc]
      initWithRegex:@"^>\\s+(.*)"
      semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeKeyword, DECodeEditorSyntaxTokenSemanticTypeLargerFontX3}
            options:NSRegularExpressionAnchorsMatchLines],
  ];
}

@end
