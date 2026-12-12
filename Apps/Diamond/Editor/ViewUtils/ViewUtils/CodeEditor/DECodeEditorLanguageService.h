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

#import <Foundation/Foundation.h>

#import <ViewUtils/DECodeEditorSyntaxToken.h>
#import <ViewUtils/DECodeEditorSyntaxTokenGenerator.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Conform to this to implement syntax highlighting and other features for a new language.
 See DECodeEditortLanguage for where these are mapped to a language enum.
 */
@protocol DECodeEditorLanguageService <NSObject>

#pragma mark - Syntax Highlighting

/**
 Use this method to setup the token generators that will be evaluated whenever the text needs to re-style.
 Each token generator here can create multiple DECodeEditorSyntaxToken which all get applied to the document
 */
- (NSArray<id<DECodeEditorSyntaxTokenGenerator>> *)syntaxTokenGenerators;

@end

NS_ASSUME_NONNULL_END
