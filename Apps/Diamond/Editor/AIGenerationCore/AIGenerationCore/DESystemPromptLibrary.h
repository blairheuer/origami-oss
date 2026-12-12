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

@interface DESystemPromptLibrary : NSObject

D_INIT_AND_NEW_UNAVAILABLE;

/// Library for JavaScript-patch system prompts (`SystemPrompts` directory).
+ (instancetype)sharedLibrary;

/// Library for Shader Layer system prompts (`ShaderSystemPrompts` directory).
/// Separate directory and selection preference from `sharedLibrary`.
+ (instancetype)sharedShaderLibrary;

- (nullable NSURL *)findOrCreateSystemPromptsDirectoryWithError:(NSError **)errorPtr;

- (void)copyBundledDefaultIfNeeded;

/// Seeds the bundled prompt resource `name` into the prompts directory under the same name, keeping an existing copy.
- (void)addBundledPromptNamed:(NSString *)name;

- (void)restoreBundledDefault;

- (NSArray<NSString *> *)availablePromptNames;

- (nullable NSString *)contentsOfPromptNamed:(NSString *)name error:(NSError **)errorPtr;

@property (nonatomic, copy) NSString *selectedPromptName;

- (nullable NSString *)selectedPromptContents;

@end

NS_ASSUME_NONNULL_END
