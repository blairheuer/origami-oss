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

#import <Utils/NSError+DEAdditions.h>

NSString *const engineErrorDomain = @"com.facebook.Diamond.engine";
NSString *const jsonErrorDomain = @"com.facebook.Diamond.json";

@implementation NSError (DEAdditions)

#pragma mark - Generic Error Helpers

+ (NSError *)errorWithDomain:(NSString *)domain code:(NSUInteger)code description:(NSString *)description
{
  return [NSError errorWithDomain:domain code:code userInfo:@{NSLocalizedDescriptionKey : description ?: @""}];
}

+ (NSError *)errorWithDomain:(NSString *)domain code:(NSUInteger)code descriptionFormat:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *const description = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);
  return [self errorWithDomain:domain code:code description:description];
}

+ (NSError *)generateErrorWithDescription:(NSString *)descriptionKey
                            failureReason:(nullable NSString *)failureReasonKey
                       recoverySuggestion:(nullable NSString *)recoverySuggestionKey
                              errorDomain:(nullable NSString *)errorDomain
                                errorCode:(NSUInteger)errorCode
{
  NSMutableDictionary *userInfo = [NSMutableDictionary new];

  userInfo[NSLocalizedDescriptionKey] = descriptionKey;
  if (failureReasonKey) {
    userInfo[NSLocalizedFailureReasonErrorKey] = failureReasonKey;
  }
  if (recoverySuggestionKey) {
    userInfo[NSLocalizedRecoverySuggestionErrorKey] = recoverySuggestionKey;
  }

  return [NSError errorWithDomain:errorDomain ?: @"com.facebook.origami.error" code:errorCode userInfo:userInfo];
}

#pragma mark - Specific Error Helpers

+ (NSError *)invalidEditError
{
  return [self _errorWithTitle:NSLocalizedString(@"Could not apply edit to composition", @"Alert text")
                   description:NSLocalizedString(
                                 @"The composition became invalid and could not be automatically corrected.", @"")];
}

+ (NSError *)invalidCompositionError
{
  return [self
    _errorWithTitle:NSLocalizedString(@"Could not load composition", @"Alert text")
        description:NSLocalizedString(@"The composition was invalid and could not be automatically corrected.", @"")];
}

+ (NSError *)failedToShareCompositionErrorWithDeviceName:(NSString *)deviceName
{
  NSString *title =
    [NSString stringWithFormat:NSLocalizedString(@"Could not export composition to %@",
                                                 @"Title for failure to share a composition to a specific device"),
                               deviceName];
  return [self _errorWithTitle:title
                   description:NSLocalizedString(@"Please ensure the device is connected and try again.", @"")];
}

+ (NSError *)insertingComponentInsideItselfError
{
  NSString *title =
    NSLocalizedString(@"Inserting not supported", @"Title for alert about inserting component inside of itself.");
  NSString *description = NSLocalizedString(@"Adding a local component inside itself isn't allowed.",
                                            @"Description for alert about inserting component inside of itself.");

  return [self _errorWithTitle:title description:description];
}

+ (NSError *)pastingComponentInsideItselfError
{
  NSString *title =
    NSLocalizedString(@"Pasting not supported", @"Title for alert about pasting component inside of itself.");
  NSString *description = NSLocalizedString(@"Adding a local component inside itself isn't allowed.",
                                            @"Description for alert about pasting component inside of itself.");

  return [self _errorWithTitle:title description:description];
}

+ (NSError *)pastePatchesMissingResourcesError
{
  NSString *message = NSLocalizedString(
    @"These items can't be pasted because the source document was closed. Please re-open the document and try copying and pasting again.",
    @"Message for when a paste cannot be completed because the source document is no longer open.");
  return [self _errorWithTitle:NSLocalizedString(@"Paste can't be completed", @"Title for failure to paste patches.")
                   description:message];
}

+ (NSError *)resourceNameMissingURL:(NSString *)resourceName
{
  NSString *message = [NSString
    stringWithFormat:NSLocalizedString(@"%@ is missing from the composition.", @"Message for missing resource URL"),
                     resourceName];
  return
    [self _errorWithTitle:NSLocalizedString(@"Resource missing URL", @"Title for resources missing from the bundle")
              description:message];
}

+ (NSError *)fileNotFound:(NSString *)path
{
  NSString *message = [NSString stringWithFormat:NSLocalizedString(@"File at path: %@ not found", nil), path];
  return [self _errorWithTitle:NSLocalizedString(@"File not found", nil) description:message];
}

+ (NSError *)_errorWithTitle:(NSString *)title description:(NSString *)description
{
  return [NSError errorWithDomain:engineErrorDomain
                             code:0
                         userInfo:@{
                           NSLocalizedRecoverySuggestionErrorKey : description,
                           NSLocalizedDescriptionKey : title,
                         }];
}

+ (NSError *)emptyNetworkResponse
{
  return [self
    _errorWithTitle:NSLocalizedString(@"Network Response was empty", @"")
        description:NSLocalizedString(@"The network call didn't raise an error, but the result is unexpectedly empty.",
                                      @"")];
}

+ (NSError *)unexpectedNetworkResponse:(NSString *)expectedResponse
{
  NSString *message = [NSString
    stringWithFormat:NSLocalizedString(@"We were expecting a valid: %@.", @"Message for unexpected network response"),
                     expectedResponse];
  return [self _errorWithTitle:NSLocalizedString(@"Unexpected Network Response", @"") description:message];
}

+ (NSError *)systemColorsMalformedJSONError
{
  NSString *message = NSLocalizedString(
    @"Got a malformed JSON from system colors endpoint. Not saving locally: please try restarting the application.",
    @"Message for when fetching colors SoT results in a JSON with an 'error' key");
  return [self _errorWithTitle:NSLocalizedString(@"Got invalid color JSON", @"Title for erroneous colors JSON.")
                   description:message];
}

+ (NSError *)errorForQueryWithMissingKey:(NSString *)missingKey
                 expectedMissingKeyClass:(Class)expectedMissingKeyClass
                             errorDomain:(nullable NSString *)errorDomain
                               errorCode:(NSUInteger)errorCode
{
  NSString *const errorDescription = NSLocalizedString(@"Failed to parse JSON query result", nil);
  NSString *const unformattedFailureReason =
    NSLocalizedString(@"Expected a nested object of type: %@ for key: %@. Instead, found nil", nil);
  NSString *const failureReason =
    [NSString stringWithFormat:unformattedFailureReason, NSStringFromClass(expectedMissingKeyClass), missingKey];

  return [NSError generateErrorWithDescription:errorDescription
                                 failureReason:failureReason
                            recoverySuggestion:nil
                                   errorDomain:errorDomain
                                     errorCode:errorCode];
}

#pragma mark - Helper Functions

void DEJSONCodingSetError(NSError *__autoreleasing __nullable *__nullable error,
                          Class modelClass,
                          NSString *propertyName,
                          id JSON)
{
  if (!error) {
    return;
  }

  *error = [NSError errorWithDomain:jsonErrorDomain
                               code:0
                           userInfo:@ {
                             NSLocalizedDescriptionKey :
                               [NSString stringWithFormat:@"Failed to parse %@ property %@", modelClass, propertyName]
                           }];
}

void DESetErrorPointer(NSError *__autoreleasing __nullable *__nullable errorPointer, NSError *error)
{
  if (!error) {
    return;
  }
  if (errorPointer) {
    *errorPointer = error;
  }
}

@end
