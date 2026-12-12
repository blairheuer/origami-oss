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

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEPatchEditorDataJavascriptPrompt : NSObject <NSCopying>

@property (nullable, nonatomic, readonly, copy) NSString *unsubmittedPrompt;
@property (nullable, nonatomic, readonly, copy) NSString *originalPrompt;
@property (nonatomic, readonly, copy) NSArray<NSString *> *additionalEdits;
@property (nonatomic, readonly) NSUInteger lastRating;
@property (nonatomic, readonly) BOOL codeEditorExpanded;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithUnsubmittedPrompt:(nullable NSString *)unsubmittedPrompt
                           originalPrompt:(nullable NSString *)originalPrompt
                          additionalEdits:(NSArray<NSString *> *)additionalEdits
                               lastRating:(NSUInteger)lastRating
                       codeEditorExpanded:(BOOL)codeEditorExpanded NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
