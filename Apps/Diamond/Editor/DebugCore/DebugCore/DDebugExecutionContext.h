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

#import <DebugCore/DDebugIdentifier.h>
#import <DebugCore/DDebugMetaExecutionContext.h>
#import <DebugCore/DDebugStore.h>

NS_ASSUME_NONNULL_BEGIN

/**
 The execution context is passed into debug commands and provides an API for reading arguments and interoping with the rest of Origami
 */
@protocol DDebugExecutionContext <NSObject>

#pragma mark - Reading arguments

/**
 If you'd rather have your command process the arguments itself then you can define NO arguments in the definition and instead use this.
 This allows you to have unnamed arguments as well!

 @return An array of all arguments, separated by spaces
 */
- (NSArray<NSString *> *)readRawArguments;

/**
 Used to determine if an optional argument was specified.

 @param argument The argument name to check for
 @return YES or NO depending on if an optional argument was given a value
 */
- (BOOL)hasValueForArgument:(NSString *)argument;

/**
 Default way to read an argument - this just returns the raw string specified in the invocation

 @param argument The argument name
 @return The string value defined by the argument
 */
- (NSString *)readArgument:(NSString *)argument;

/**
 Reads a value and converts it into an identifier. This returns DEIdentifierInvalid if the argument is not of an identifier type

 @param argument The argument name
 @return The identifier value of the argument
 */
- (DDebugIdentifier)readArgumentAsIdentifier:(NSString *)argument;

/**
 Reads a value and converts it into a number. This returns CGFLOAT_MAX if the argument is not a numeric type

 @param argument The argument name
 @return The numeric value of the argument
 */
- (CGFloat)readArgumentAsNumber:(NSString *)argument;

/**
 The document associated with this debug context. NSDocument because not all subclasses of this may be able to import DEDocument.
 For global commands, this will be nil. If you've written a command expecting this to be non-nil then ensure it's flagged as a document command
 */
@property (nullable, nonatomic, readonly, strong) NSDocument *currentDocument;

#pragma mark - Info

- (DDebugStore *)debugStoreForKey:(NSString *)key;

#pragma mark - Advanced

- (id<DDebugMetaExecutionContext>)metaContext;

@end

NS_ASSUME_NONNULL_END
