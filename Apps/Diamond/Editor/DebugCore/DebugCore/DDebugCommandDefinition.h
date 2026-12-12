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

#import <DebugCore/DDebugArgumentType.h>

@protocol DDebugConsoleOutput;

NS_ASSUME_NONNULL_BEGIN

/**
 Commands can provide a block to output their description rather than just passing a string. This allows for more customization and formatting.
 This is useful for bigger commands that want to provide more info when the `help` command is used
 */
typedef void (^DDebugCommandDefinitionDescriptionBlock)(const id<DDebugConsoleOutput> output);

typedef NS_ENUM(NSUInteger, DDebugCommandType) {
  /**
   Global commands get nil for the current document and are good for commands that
   don't need any state. Useful for writing commands to test pieces of infra or do something like generate files.
   */
  DDebugCommandTypeGlobal,

  /**
   More often than not you'll want the command to be a document command. These commands can only
   be executed from a debug console of an open document and allow you to read state from the document
   as well as hook into certain document events.
   */
  DDebugCommandTypeDocument,
};

// Helper class to get info about an argument
@interface DDebugArgumentInfo : NSObject
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *shortName;
@property (nonatomic, readonly, copy) NSString *argumentDescription;
@property (nonatomic, readonly, assign) BOOL optional;
@property (nonatomic, readonly, assign) DDebugArgumentType type;
@end

/**
 Describes how a debug command is invoked, including arguments. This allows the debug system
 the ability to auto-cast arguments into the correct type
 */
@interface DDebugCommandDefinition : NSObject

/**
 Creates a new command definition with the string keyword used to invoke the command (e.g. 'findport')

 @param command The keyword used to invoke this command
 @param type Specifies if this command needs to read document state or if it can be run without any document information
 @param description The description of what this command does. This shouldn't include info about arguments. They will be deduced.
 @return A new definition object where arguments for the command can be defined
 */
+ (instancetype)definitionWithInvocationCommand:(NSString *)command
                                           type:(DDebugCommandType)type
                                    description:(NSString *)description;

/**
 Creates a new command definition with the string keyword used to invoke the command (e.g. 'findport'). This initializer allows
 you to provide a block rather than just a string description. When the `help` command is used, the block will be invoked with the current
 output buffer, allowing you to print formatted text and easily do multiline and complex descriptions

 @param command The keyword used to invoke this command
 @param type Specifies if this command needs to read document state or if it can be run without any document information
 @param descriptionOutputBlock The block that will be called to print the description as needed
 @return A new definition object where arguments for the command can be defined
 */
+ (instancetype)definitionWithInvocationCommand:(NSString *)command
                                           type:(DDebugCommandType)type
                         descriptionOutputBlock:(DDebugCommandDefinitionDescriptionBlock)descriptionOutputBlock;

/**
 Registers a new argument of type

 @param type The type of the argument. Default is string
 @param name The full name of the argument - this shouldn't include any spaces (e.g. 'patch')
 @param shortName The short name (e.g. 'p'). Commands can be invoked with either -name or -shortName such as (--patch X or -p X)
 @param optional Whether this parameter is optional or required
 @param description A short description about what this argument is for
 */
- (void)addArgumentWithType:(DDebugArgumentType)type
                       name:(NSString *)name
                  shortName:(NSString *)shortName
                   optional:(BOOL)optional
                description:(NSString *)description;

#pragma mark - Info about the command

/**
 Gets the command string used to invoke this debug command
 */
@property (nonatomic, readonly, copy) NSString *command;

/**
 Returns how many arguments we (at least) expect
 */
@property (nonatomic, readonly, assign) NSUInteger requiredArgumentCount;

/**
 Gets the type of this debug command
 */
@property (nonatomic, readonly, assign) DDebugCommandType commandType;

/**
 Returns YES if command is the same keyword used to invoke this command.

 @param command The command string to check against - this will be made lowercase and have whitespace stripped
 @return YES if the command matches, otherwise NO.
 */
- (BOOL)commandMatches:(NSString *)command;

/**
 Gets all the arguments added with -addArgumentWithType:
 */
@property (nonatomic, readonly) NSArray<DDebugArgumentInfo *> *allArguments;

/**
 This can be used to print the help description of the debug command into the specified output buffer
 */
- (void)printDescriptionWithOutput:(id<DDebugConsoleOutput>)output;

@end

NS_ASSUME_NONNULL_END
