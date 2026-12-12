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

/**
 * Represents a single compilation error from SKSL compilation.
 */
@interface DESKSLCompilationError : NSObject

@property (nonatomic, readonly) NSInteger line;
@property (nonatomic, readonly) NSInteger startOffset;
@property (nonatomic, readonly) NSInteger endOffset;
@property (nonatomic, readonly, copy) NSString *message;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLine:(NSInteger)line
                 startOffset:(NSInteger)startOffset
                   endOffset:(NSInteger)endOffset
                     message:(NSString *)message NS_DESIGNATED_INITIALIZER;

@end

/**
 * Result of SKSL to Metal compilation.
 */
@interface DESKSLCompilationResult : NSObject

@property (nonatomic, readonly) BOOL success;
@property (nonatomic, readonly, copy) NSArray<DESKSLCompilationError *> *errors;
@property (nullable, nonatomic, readonly, copy) NSString *metalSource;
@property (nullable, nonatomic, readonly, copy) NSString *uniformsJSON;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSuccess:(BOOL)success
                         errors:(NSArray<DESKSLCompilationError *> *)errors
                    metalSource:(nullable NSString *)metalSource
                   uniformsJSON:(nullable NSString *)uniformsJSON NS_DESIGNATED_INITIALIZER;

@end

/**
 * Wrapper for the shadercore SKSLShaderCompiler.
 * Compiles SKSL source to Metal and extracts uniform information.
 */
@interface DESKSLCompiler : NSObject

/**
 * Compiles SKSL source code.
 * @param skslSource The SKSL source code to compile.
 * @return A DESKSLCompilationResult with success status, errors (if any), and Metal source.
 */
+ (DESKSLCompilationResult *)compileSource:(NSString *)skslSource;

@end

NS_ASSUME_NONNULL_END
