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

#import <DebugCore/DDebugCommandDefinition.h>
#import <Utils/DDefines.h>

@class NSDocument;

D_EXTERN NSString *DDebugConsoleArgumentErrorDomain;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DDebugConsoleCommandController : NSObject

@property (nonatomic, readonly, assign) NSUInteger globalCommandCount;
@property (nonatomic, readonly, assign) NSUInteger documentCommandCount;

/**
 This method automatically loads all classes inherting from DDebugCommand as available commands
 this method could also be called from cocoascript to inject custom cocoascript runtime commands
 */
- (void)loadAllCommands;

- (NSDictionary<NSString *, Class> *)allCommandsForDocument:(nullable NSDocument *)document;

/**
 This returns a class which is a subclass of DDebugCommand.
 */
- (nullable Class)debugCommandForString:(NSString *)string type:(DDebugCommandType)type;

- (NSArray<NSString *> *)availableCommandActionsForType:(DDebugCommandType)type;

/**
 Parses the command argument string and returns a map of argument name to boxed value, or nil with an error if one of the arguments is invalid

 @param argumentsString The arguments string (without the command)
 @param definition The definition to compare against
 @param error An error pointer, which will be written to if the arguments are invalid
 @return Either a dictionary map of values, or nil if there was an error
 */
- (nullable NSDictionary<NSString *, id> *)parseCommandArguments:(NSString *)argumentsString
                                                      definition:(DDebugCommandDefinition *)definition
                                                           error:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
