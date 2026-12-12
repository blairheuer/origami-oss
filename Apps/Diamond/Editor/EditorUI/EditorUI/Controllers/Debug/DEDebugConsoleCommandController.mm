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

#import "DEDebugConsoleCommandController.h"

#import <objc/runtime.h>

#import <DebugCore/DebugCore.h>
#import <Log/DLog.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSNumberFormatter+DEAdditions.h>
#import <diamond/utils/string.h>

NSString *DDebugConsoleArgumentErrorDomain = @"DDebugConsoleArgumentErrorDomain";

#pragma mark - DDebugCommandKey

// Small object we use as a temporary key when loading commands
@interface DDebugCommandKey : NSObject <NSCopying>
@property (nonatomic, strong) NSString *commandName;
@property (nonatomic, assign) DDebugCommandType commandType;
+ (instancetype)keyWithCommandDefinition:(DDebugCommandDefinition *)definition;
@end

@implementation DDebugCommandKey
+ (instancetype)keyWithCommandDefinition:(DDebugCommandDefinition *)definition
{
  DDebugCommandKey *key = [[self alloc] init];
  if (!key) {
    return nil;
  }
  key->_commandType = definition.commandType;
  key->_commandName = definition.command;
  return key;
}

- (id)copyWithZone:(NSZone *)zone
{
  DDebugCommandKey *copyKey = [DDebugCommandKey new];
  copyKey->_commandType = _commandType;
  copyKey->_commandName = [_commandName copy];
  return copyKey;
}

- (NSUInteger)hash
{
  // Not perfect but good enough for our usecase
  return self.commandName.hash ^ self.commandType;
}

- (BOOL)isEqual:(id)object
{
  if (DDebugCommandKey *const other = DESafeCastToClass(object, DDebugCommandKey)) {
    return [object isKindOfClass:self.class] && [other.commandName isEqualToString:self.commandName] &&
      other.commandType == self.commandType;
  }
  return NO;
}

@end

#pragma mark - DDebugConsoleCommandController

@implementation DDebugConsoleCommandController {
  NSDictionary<NSString *, Class> *_availableCommandsForDocumentContext;
  NSDictionary<NSString *, Class> *_availableCommandsForGlobalContext;
  NSArray<NSString *> *_sortedCommandNamesForDocumentContext;
  NSArray<NSString *> *_sortedCommandNamesForGlobalContext;
}

- (void)loadAllCommands
{
  NSMutableDictionary<DDebugCommandKey *, Class> *commands = [NSMutableDictionary new];

  int classCount = objc_getClassList(NULL, 0);
  Class *classes = NULL;

  classes = (__unsafe_unretained Class *)malloc(sizeof(Class) * classCount);
  classCount = objc_getClassList(classes, classCount);

  for (NSUInteger i = 0; i < classCount; i++) {
    const Class clazz = classes[i];

    // Is this a command?
    Class superClass = clazz;
    do {
      superClass = class_getSuperclass(superClass);
    } while (superClass && superClass != DDebugCommand.class);

    if (superClass) {
      // Get the definition and make sure this command has a unique keyword to invoke it
      DDebugCommandDefinition *definition = [clazz commandDefinition];
      if (definition.command.length) {
        // See if a command with this trigger is already registered
        DDebugCommandKey *const newKey = [DDebugCommandKey keyWithCommandDefinition:definition];
        DDebugCommandKey *const existing = [commands.allKeys
          de_firstObjectPassingTest:^BOOL(DDebugCommandKey *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
            return [obj.commandName isEqualToString:newKey.commandName];
          }];
        if (existing) {
          DLogDebug(@"Command %@ is already registered with class %@",
                    definition.command,
                    NSStringFromClass(commands[existing]));
          continue;
        }

        // Register this class
        commands[newKey] = clazz;
      }
    }
  }

  _availableCommandsForGlobalContext = [commands mapKeys:^NSString *(DDebugCommandKey *key, Class obj, BOOL *stop) {
    if (key.commandType == DDebugCommandTypeGlobal) {
      return key.commandName;
    }
    return nil;
  }];
  _sortedCommandNamesForGlobalContext =
    [_availableCommandsForGlobalContext.allKeys sortedArrayUsingSelector:@selector(localizedCompare:)];
  _globalCommandCount = _availableCommandsForGlobalContext.count;
  _availableCommandsForDocumentContext = [commands mapKeys:^NSString *(DDebugCommandKey *key, Class obj, BOOL *stop) {
    return key.commandName;
  }];
  _sortedCommandNamesForDocumentContext =
    [_availableCommandsForDocumentContext.allKeys sortedArrayUsingSelector:@selector(localizedCompare:)];
  _documentCommandCount = _sortedCommandNamesForDocumentContext.count;
  free(classes);
}

- (NSDictionary<NSString *, Class> *)allCommandsForDocument:(nullable NSDocument *)document
{
  if (document) {
    return _availableCommandsForDocumentContext;
  }
  return _availableCommandsForGlobalContext;
}

- (NSDictionary<NSString *, Class> *)_commandsForType:(DDebugCommandType)type
{
  return type == DDebugCommandTypeGlobal ? _availableCommandsForGlobalContext : _availableCommandsForDocumentContext;
}

- (Class)debugCommandForString:(NSString *)string type:(DDebugCommandType)type
{
  string = string.lowercaseString;

  NSDictionary<NSString *, Class> *const commandsForType = [self _commandsForType:type];

  // first let's try direct match
  if (const auto command = commandsForType[string]) {
    return command;
  }
  // if no direct match, prefix
  const auto matches = [commandsForType.allKeys filter:^BOOL(NSString *key) {
    return [key hasPrefix:string];
  }];

  // if there's ambiguity in the prefix search, return nil
  return (matches.count == 1 ? commandsForType[matches.firstObject] : nil);
}

- (NSArray<NSString *> *)availableCommandActionsForType:(DDebugCommandType)type
{
  return type == DDebugCommandTypeGlobal ? _sortedCommandNamesForGlobalContext : _sortedCommandNamesForDocumentContext;
}

#pragma mark - Command Parsing

static NSError *makeError(NSUInteger code, NSString *const format, ...)
{
  va_list args;
  va_start(args, format);
  NSString *localizedError = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);
  return [NSError errorWithDomain:DDebugConsoleArgumentErrorDomain
                             code:code
                         userInfo:@ {NSLocalizedDescriptionKey : localizedError}];
}

static DDebugArgumentInfo *getArgumentInfo(DDebugCommandDefinition *const definition, NSString *const name)
{
  for (DDebugArgumentInfo *info in definition.allArguments) {
    if ([info.name isEqualToString:name] || [info.shortName isEqualToString:name]) {
      return info;
    }
  }
  return nil;
}

static id castBufferToArgumentType(NSString *const buffer, DDebugArgumentInfo *const arg, NSError **error)
{
  // Helper so we don't have to check the pointer everytime
  const auto setError = [&error](NSError *const e) {
    if (error) {
      *error = e;
    }
  };

  if (!arg) {
    setError(makeError(0, @"Unknown argument name %@. Not sure how to handle this \u00AF\\_(\u30C4)_/\u00AF", buffer));
    return nil;
  }

  id boxed = nil;
  switch (arg.type) {
    // Coerce into a DEIdentifier
    case DDebugArgumentTypeIdentifier: {
      const std::optional<uint64_t> identifierValue =
        diamond::string::stringToIdentifier(diamond::fromNSString(buffer));
      if (!identifierValue.has_value()) {
        setError(makeError(0, @"Failed to parse %@ into identifier for argument %@", buffer, arg.name));
        return nil;
      }
      boxed = @(identifierValue.value());
      break;
    }

    // Coerce into a number (floating point)
    case DDebugArgumentTypeNumber: {
      boxed = [[NSNumberFormatter floatFormatter] numberFromString:buffer];
      if (!boxed) {
        setError(makeError(0, @"Failed to parse %@ into number for argument %@", buffer, arg.name));
        return nil;
      }
      break;
    }

    // Anything else is just treated as a string
    case DDebugArgumentTypeAny:
    case DDebugArgumentTypeString:
    default:
      boxed = buffer;
      break;
  }
  return boxed;
}

- (nullable NSDictionary<NSString *, id> *)parseCommandArguments:(NSString *)argumentsString
                                                      definition:(DDebugCommandDefinition *)definition
                                                           error:(NSError **)error
{
  // Helper Fn to make errors
  NSError * (^makeError)(NSString *, ...) = ^(NSString *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    NSString *localizedError = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    return [NSError errorWithDomain:DDebugConsoleArgumentErrorDomain
                               code:0
                           userInfo:@{NSLocalizedDescriptionKey : localizedError}];
  };

  if (argumentsString.length == 0) {
    if (definition.requiredArgumentCount > 0) {
      if (error) {
        *error = makeError(@"Expected at least %lu argument(s) but got none", definition.requiredArgumentCount);
      }
      return nil;
    }
  }

  // The following variables keep track of state during iteration
  // Can be nil if it's an arg that hasn't been defined on the DDebugCommandDefinition. This is ok, we'll still parse it as a string arg
  DDebugArgumentInfo *currentInfo;
  // Will be set to any input token starting with -
  NSString *currentArgName;
  // Used to keep track of argument values before we finish processing. Because we strip whitespace, if you had something like
  // -s Hello this is some content -f OtherArg you would actually end up with Hellothisissomecontent as the value for -s.
  NSString *currentValueBuffer = @"";
  // Keeps track of our output
  NSMutableDictionary<NSString *, id> *parsedArguments = [NSMutableDictionary dictionary];

  // These are some inline helpers to prevent repeating some code
  const auto processBuffer = [&currentValueBuffer, &parsedArguments, &currentInfo, &currentArgName]() {
    if (!currentInfo && !currentArgName) {
      // Nothing to set this buffer to, just ignore it
      currentValueBuffer = @"";
      return;
    }

    if (currentValueBuffer.length == 0) {
      if (currentInfo && currentInfo.type == DDebugArgumentTypeAny) {
        // Arguments that have type any doesn't have a value
        parsedArguments[currentArgName] = @"";
      }
    }

    // Is this an arg that wasn't defined?
    if (!currentInfo) {
      // Set this as a string value arg
      parsedArguments[currentArgName] = currentValueBuffer;
      currentValueBuffer = @"";
      return;
    }

    // Process as a regular arg value
    NSError *castError = nil;
    const id value = castBufferToArgumentType(currentValueBuffer, currentInfo, &castError);
    // Set as a string argument if the cast to type failed
    parsedArguments[currentInfo.name] = (!value || castError) ? currentValueBuffer : value;
    currentValueBuffer = @"";
  };

  // Here's how we want to process our args stack:
  // For each token in the stack
  // If the token is empty then pop it out of the stack and continue
  // If the token starts with -
  // If we have a current buffer we haven't processed then process it now as part of the last argument
  // Look up information for the arg name
  // If it exists
  // Keep track of it so we can read the value next iteration and cast to the right type
  // Else
  // Keep track of the name as we should still record this as a parameter
  // Else Token does NOT start with -
  // Append the input into the current buffer and continue
  // At the end of iterating tokens, if there's content in our buffer then process it one last time

  // Split our entry by whitespace and process as individual tokens
  NSArray<NSString *> *const tokens =
    [argumentsString componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
  for (NSString *const token in tokens) {
    // Check for an empty token
    if ([token stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet].length == 0) {
      // Continue
      continue;
    }
    if (token.length > 1 && [token hasPrefix:@"-"]) {
      // Start of a new argument, flush any existing buffer
      processBuffer();
      // Record this new argument name
      currentArgName = [token substringFromIndex:1];
      currentInfo = getArgumentInfo(definition, currentArgName);
      // Continue to hopefully process the value
      continue;
    }
    // Record this as a regular text buffer
    currentValueBuffer = [currentValueBuffer stringByAppendingString:token];
  }
  // Flush our buffer one more time to ensure we processed everything
  processBuffer();

  if (parsedArguments.count < definition.requiredArgumentCount) {
    // We failed to parse at least the arguments we need, this is an error
    if (error) {
      *error = makeError(
        @"Expected at least %lu argument(s) but only got %lu", definition.requiredArgumentCount, parsedArguments.count);
    }
    return nil;
  }

  return parsedArguments;
}

@end
