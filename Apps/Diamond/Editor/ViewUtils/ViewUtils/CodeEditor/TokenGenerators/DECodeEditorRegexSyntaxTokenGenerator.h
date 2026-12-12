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

#import <vector>

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DECodeEditorSyntaxToken.h>
#import <ViewUtils/DECodeEditorSyntaxTokenGenerator.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Parses the text using a regular expression and builds syntax tokens with a given style
 */
@interface DECodeEditorRegexSyntaxTokenGenerator : NSObject <DECodeEditorSyntaxTokenGenerator>
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRegex:(NSString *)regex
                semanticTypes:(std::vector<DECodeEditorSyntaxTokenSemanticType>)semanticTypes;

- (instancetype)initWithRegex:(NSString *)regex
                semanticTypes:(std::vector<DECodeEditorSyntaxTokenSemanticType>)semanticTypes
                      options:(NSRegularExpressionOptions)options NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
