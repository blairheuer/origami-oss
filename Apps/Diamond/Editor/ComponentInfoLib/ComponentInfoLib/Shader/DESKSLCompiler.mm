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

#import "DESKSLCompiler.h"

#import <diamond/shadercore/SKSLShaderCompiler.h>

NS_ASSUME_NONNULL_BEGIN

using namespace diamond::shadercore;

#pragma mark - DESKSLCompilationError

@implementation DESKSLCompilationError

- (instancetype)initWithLine:(NSInteger)line
                 startOffset:(NSInteger)startOffset
                   endOffset:(NSInteger)endOffset
                     message:(NSString *)message
{
  self = [super init];
  if (self) {
    _line = line;
    _startOffset = startOffset;
    _endOffset = endOffset;
    _message = [message copy];
  }
  return self;
}

@end

#pragma mark - DESKSLCompilationResult

@implementation DESKSLCompilationResult

- (instancetype)initWithSuccess:(BOOL)success
                         errors:(NSArray<DESKSLCompilationError *> *)errors
                    metalSource:(nullable NSString *)metalSource
                   uniformsJSON:(nullable NSString *)uniformsJSON
{
  self = [super init];
  if (self) {
    _success = success;
    _errors = [errors copy];
    _metalSource = [metalSource copy];
    _uniformsJSON = [uniformsJSON copy];
  }
  return self;
}

@end

#pragma mark - DESKSLCompiler

@implementation DESKSLCompiler

+ (DESKSLCompilationResult *)compileSource:(NSString *)skslSource
{
  if (skslSource.length == 0) {
    DESKSLCompilationError *emptyError = [[DESKSLCompilationError alloc] initWithLine:1
                                                                          startOffset:0
                                                                            endOffset:0
                                                                              message:@"Empty shader source"];
    return [[DESKSLCompilationResult alloc] initWithSuccess:NO errors:@[ emptyError ] metalSource:nil uniformsJSON:nil];
  }

  std::string source = [skslSource UTF8String];
  CompilationResult result = SKSLShaderCompiler::compile(source);

  if (!result.success) {
    NSMutableArray<DESKSLCompilationError *> *errors = [NSMutableArray array];
    for (const ShaderError &error : result.errors) {
      DESKSLCompilationError *objcError = [[DESKSLCompilationError alloc] initWithLine:error.line
                                                                           startOffset:error.startOffset
                                                                             endOffset:error.endOffset
                                                                               message:@(error.message.c_str())];
      [errors addObject:objcError];
    }
    return [[DESKSLCompilationResult alloc] initWithSuccess:NO errors:errors metalSource:nil uniformsJSON:nil];
  }

  NSString *metalSource = nil;
  NSString *uniformsJSON = nil;

  if (result.metalOutput.has_value()) {
    metalSource = @(result.metalOutput->metalSource.c_str());

    // Build uniforms JSON, folding //@origami annotations into each entry.
    NSMutableArray *uniformsArray = [NSMutableArray array];
    for (const UniformInfo &uniform : result.uniforms) {
      NSMutableDictionary *uniformDict = [@{
        @"name" : @(uniform.name.c_str()),
        @"type" : @(skslTypeName(uniform.type).c_str()),
        @"isColor" : @(uniform.type == UniformType::Color),
        @"columns" : @(uniform.columns),
        @"rows" : @(uniform.rows),
        @"sizeInBytes" : @(uniform.sizeInBytes),
        @"offsetInBuffer" : @(uniform.offsetInBuffer),
        @"isArray" : @(uniform.isArray),
        @"arrayCount" : @(uniform.arrayCount),
      } mutableCopy];

      auto annotationIt = result.annotations.find(uniform.name);
      if (annotationIt != result.annotations.end()) {
        const auto &ann = annotationIt->second;
        if (!ann.defaultValue.empty()) {
          NSMutableArray *defaults = [NSMutableArray arrayWithCapacity:ann.defaultValue.size()];
          for (double v : ann.defaultValue) {
            [defaults addObject:@(v)];
          }
          uniformDict[@"defaultValue"] = defaults;
        }
        if (ann.minValue.has_value()) {
          uniformDict[@"minValue"] = @(*ann.minValue);
        }
        if (ann.maxValue.has_value()) {
          uniformDict[@"maxValue"] = @(*ann.maxValue);
        }
        if (!ann.uiType.empty()) {
          uniformDict[@"uiType"] = @(ann.uiType.c_str());
        }
      }

      [uniformsArray addObject:uniformDict];
    }

    NSError *jsonError = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:uniformsArray options:0 error:&jsonError];
    if (jsonData && !jsonError) {
      uniformsJSON = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    }
  }

  return [[DESKSLCompilationResult alloc] initWithSuccess:YES
                                                   errors:@[]
                                              metalSource:metalSource
                                             uniformsJSON:uniformsJSON];
}

@end

NS_ASSUME_NONNULL_END
