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

#import <Utils/DDefines.h>
#import <ViewUtils/DECodeEditorLanguageService.h>

// TODO(Stack): Port over JSON highlighting. Right now i'm implementing JS this way but it'd be good to have one consistent editor
/**
 Add support for new languages here, then implement an object that conforms to
 DECodeEditorSyntaxHighlighter and return an instance in the map function defined below.
 */
typedef NS_ENUM(NSUInteger, DECodeEditorLanguage) {
  DECodeEditorLanguageJavaScript,
  DECodeEditorLanguageMarkdown,
};

D_EXTERN id<DECodeEditorLanguageService> DECodeEditorLanguageServiceForLanguage(DECodeEditorLanguage language);
