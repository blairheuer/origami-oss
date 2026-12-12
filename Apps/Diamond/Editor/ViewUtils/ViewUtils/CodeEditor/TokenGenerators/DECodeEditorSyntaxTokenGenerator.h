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

#import <Foundation/Foundation.h>

#import <ViewUtils/DECodeEditorSyntaxToken.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Token generators are responsible for parsing text (often with something like regex)
 and returning a set of DECodeEditorSyntaxToken that will be applied to the text.
 */
@protocol DECodeEditorSyntaxTokenGenerator <NSObject>

- (std::vector<DECodeEditorSyntaxToken>)generateTokensFromText:(NSString *)text;

@end

NS_ASSUME_NONNULL_END
