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

#import "DDebugCommandDefinition.h"

#import <Utils/DESafeAccess.h>

#import "DDebugConsoleOutput.h"

@interface DDebugArgumentInfo ()
@property (nonatomic, readwrite, copy) NSString *name;
@property (nonatomic, readwrite, copy) NSString *shortName;
@property (nonatomic, readwrite, copy) NSString *argumentDescription;
@property (nonatomic, readwrite, assign) BOOL optional;
@property (nonatomic, readwrite, assign) DDebugArgumentType type;
@end

@implementation DDebugArgumentInfo
@end

NS_INLINE NSString *sanitizedCommand(NSString *command)
{
  return [[command lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
};

@implementation DDebugCommandDefinition {
  NSMutableArray<DDebugArgumentInfo *> *_arguments;
  DDebugCommandDefinitionDescriptionBlock _descriptionBlock;
}

+ (instancetype)definitionWithInvocationCommand:(NSString *)command
                                           type:(DDebugCommandType)type
                                    description:(nonnull NSString *)description
{
  return [self definitionWithInvocationCommand:command
                                          type:type
                        descriptionOutputBlock:^(const id<DDebugConsoleOutput> output) {
                          [output writeLine:description];
                        }];
}

+ (instancetype)definitionWithInvocationCommand:(NSString *)command
                                           type:(DDebugCommandType)type
                         descriptionOutputBlock:(DDebugCommandDefinitionDescriptionBlock)descriptionOutputBlock
{
  DDebugCommandDefinition *definition = [[self alloc] init];
  if (!definition) {
    return nil;
  }

  definition->_commandType = type;
  definition->_command = [sanitizedCommand(command) copy];
  definition->_descriptionBlock = [descriptionOutputBlock copy];
  definition->_arguments = [NSMutableArray array];

  return definition;
}

- (void)addArgumentWithType:(DDebugArgumentType)type
                       name:(NSString *)name
                  shortName:(NSString *)shortName
                   optional:(BOOL)optional
                description:(NSString *)description
{
  DDebugArgumentInfo *info = [[DDebugArgumentInfo alloc] init];
  info.name = [name copy];
  info.shortName = [shortName copy];
  info.argumentDescription = [description copy];
  info.type = type;
  info.optional = optional;
  [_arguments addObject:info];

  // Keep track of required arguments
  if (!optional) {
    _requiredArgumentCount++;
  }
}

- (NSArray<DDebugArgumentInfo *> *)allArguments
{
  return _arguments;
}

- (BOOL)commandMatches:(NSString *)command
{
  return [sanitizedCommand(command) isEqualToString:_command];
}

- (void)printDescriptionWithOutput:(id<DDebugConsoleOutput>)output
{
  DESafeCallBlock(_descriptionBlock, output);
}

@end
