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

@class DEAIGenerationRequestTarget;

NS_ASSUME_NONNULL_BEGIN

/**
 The result of a patch-prompt AI request, expressed independently of the
 underlying (Javascript or shader) request manager. Content providers translate
 their concrete result objects into this shared type.
 */
D_FINAL_CLASS
@interface DEPatchPromptRequestOutcome : NSObject

/// The prompt that produced this outcome.
@property (nonatomic, readonly, copy) NSString *prompt;
/// The generated source, or nil on error.
@property (nullable, nonatomic, readonly, copy) NSString *resultSource;
/// An optional title the model suggested for the patch.
@property (nullable, nonatomic, readonly, copy) NSString *title;
/// The error, if the request failed.
@property (nullable, nonatomic, readonly, strong) NSError *error;
/// YES if this was an edit of an existing source rather than a fresh generation.
@property (nonatomic, readonly, assign) BOOL edited;
/// The model/agent that served the request (may differ from the selected one on fallback).
@property (nullable, nonatomic, readonly, strong) DEAIGenerationRequestTarget *requestTarget;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPrompt:(NSString *)prompt
                  resultSource:(nullable NSString *)resultSource
                         title:(nullable NSString *)title
                         error:(nullable NSError *)error
                 requestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
                        edited:(BOOL)edited NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
