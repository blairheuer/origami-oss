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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const engineErrorDomain;
extern NSString *const jsonErrorDomain;

@interface NSError (DEAdditions)

#pragma mark - Generic Error Helpers

+ (NSError *)errorWithDomain:(NSString *)domain code:(NSUInteger)code description:(NSString *)description;

+ (NSError *)errorWithDomain:(NSString *)domain
                        code:(NSUInteger)code
           descriptionFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(3, 4);

+ (NSError *)generateErrorWithDescription:(NSString *)descriptionKey
                            failureReason:(nullable NSString *)failureReasonKey
                       recoverySuggestion:(nullable NSString *)recoverySuggestionKey
                              errorDomain:(nullable NSString *)errorDomain
                                errorCode:(NSUInteger)errorCode;

#pragma mark - Specific Error Helpers

+ (NSError *)invalidEditError;

+ (NSError *)invalidCompositionError;

+ (NSError *)failedToShareCompositionErrorWithDeviceName:(NSString *)deviceName;

+ (NSError *)pastePatchesMissingResourcesError;

+ (NSError *)insertingComponentInsideItselfError;

+ (NSError *)pastingComponentInsideItselfError;

+ (NSError *)fileNotFound:(NSString *)path;

+ (NSError *)resourceNameMissingURL:(NSString *)resourceName;

+ (NSError *)emptyNetworkResponse;

+ (NSError *)unexpectedNetworkResponse:(NSString *)expectedResponse;

+ (NSError *)systemColorsMalformedJSONError;

+ (NSError *)errorForQueryWithMissingKey:(NSString *)missingKey
                 expectedMissingKeyClass:(Class)expectedMissingKeyClass
                             errorDomain:(nullable NSString *)errorDomain
                               errorCode:(NSUInteger)errorCode;

#pragma mark - Helper Functions

D_EXTERN void DEJSONCodingSetError(NSError *__autoreleasing __nullable *__nullable error,
                                   Class modelClass,
                                   NSString *propertyName,
                                   id JSON);

// Helper function to avoid if (error) { *error = X; }
D_EXTERN void DESetErrorPointer(NSError *__autoreleasing __nullable *__nullable errorPointer, NSError *_Nullable error);

@end

NS_ASSUME_NONNULL_END
