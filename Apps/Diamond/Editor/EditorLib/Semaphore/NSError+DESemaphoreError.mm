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

#import "NSError+DESemaphoreError.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>

#import "DESemaphoreHelper.h"

NSString *const kDESemaphoreErrorDomain = @"com.facebook.origami.semaphore.errors";

@implementation NSError (DESemaphoreError)

#pragma mark - General

+ (instancetype)semaphoreErrorInitFailed
{
  NSString *failure = NSLocalizedString(@"Failed to initialize semaphore reader.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeInitFailed failure:failure];
}

+ (instancetype)semaphoreErrorVersion:(NSString *)version belowMinimum:(NSString *)minimum
{
  NSString *format = NSLocalizedString(@"Semaphore version %1$@ is below minimum supported version %2$@.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeVersionBelowMinimum
                               failure:[NSString stringWithFormat:format, version, minimum]];
}

+ (instancetype)semaphoreErrorVersion:(NSString *)version aboveMaximum:(NSString *)maximum
{
  NSString *format = NSLocalizedString(@"Semaphore version %1$@ is above maximum supported version %2$@.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeVersionAboveMaximum
                               failure:[NSString stringWithFormat:format, version, maximum]];
}

+ (instancetype)semaphoreErrorVersionMissing
{
  NSString *failure = NSLocalizedString(@"Semaphore version is missing from semaphore data.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeVersionMissing failure:failure];
}

+ (instancetype)semaphoreErrorNoSemaphoreData
{
  NSString *failure = NSLocalizedString(@"No semaphore data provided.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeNoSemaphoreData failure:failure];
}

+ (instancetype)semaphoreErrorUnsupportedCommand:(NSString *)command
{
  NSString *format = NSLocalizedString(@"Unsupported semaphore command: %1$@.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeUnsupportedCommand
                               failure:[NSString stringWithFormat:format, command]];
}

+ (instancetype)semaphoreErrorUnableToGetSemaphoreFromPasteboard
{
  NSString *failure = NSLocalizedString(@"Unable to get semaphore from pasteboard.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeUnableToGetSemaphoreFromPasteboard failure:failure];
}

+ (instancetype)semaphoreErrorPatchUnavailable:(NSString *)prototype
{
  NSString *format = NSLocalizedString(@"Required patch with prototype \"%1$@\" unavailable.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodePatchUnavailable
                               failure:[NSString stringWithFormat:format, prototype]];
}

#pragma mark - Images

+ (instancetype)semaphoreErrorImageInvalidIdentifier:(id)rawValue
{
  NSString *format = NSLocalizedString(@"Image had invalid identifier value (%1$@).", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageInvalidIdentifier
                               failure:[NSString stringWithFormat:format, rawValue]];
}

+ (instancetype)semaphoreErrorImageDecodingFailed
{
  NSString *failure = NSLocalizedString(@"Unable to decode base64 encoded image data.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageDecodingFailed failure:failure];
}

+ (instancetype)semaphoreErrorImageDownloadFailed
{
  NSString *failure = NSLocalizedString(@"Unable to download image data from URL.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageDownloadFailed failure:failure];
}

+ (instancetype)semaphoreErrorImageWithIdentifierNotFound:(NSString *)identifier
{
  NSString *format = NSLocalizedString(@"Image with identifier (%1$@) not found.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageWithIdentifierNotFound
                               failure:[NSString stringWithFormat:format, identifier]];
}

+ (instancetype)semaphoreErrorImageUploadToEngineFailed
{
  NSString *failure = NSLocalizedString(@"No valid image identifier for image layer.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageUploadToEngineFailed failure:failure];
}

+ (instancetype)semaphoreErrorImageNotProvided
{
  NSString *failure = NSLocalizedString(@"Image not provided with data or url.", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeImageNotProvided failure:failure];
}

#pragma mark - Layers

+ (instancetype)semaphoreErrorMissingLayerKeyPath:(NSString *)layerKeyPath
{
  NSString *format = NSLocalizedString(@"Missing data for layer key path (%1$@).", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeMissingLayerKeyPath
                               failure:[NSString stringWithFormat:format, layerKeyPath]];
}

+ (instancetype)semaphoreErrorInvalidValue:(NSString *)value forLayerKeyPath:(NSString *)layerKeyPath
{
  NSString *format = NSLocalizedString(@"Invalid value (%1$@) for layer key path (%2$@).", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeInvalidValueForLayerKeyPath
                               failure:[NSString stringWithFormat:format, value, layerKeyPath]];
}

+ (instancetype)semaphoreErrorNoPortWithTag:(DEIdentifier)portTag onPatchWithPrototype:(NSString *)prototype
{
  NSString *format = NSLocalizedString(@"No port with tag (%1$d) on layer with prototype (%2$@).", @"");
  return [self _semaphoreErrorWithCode:DESemaphoreErrorCodeNoPortWithTagOnPatchWithPrototype
                               failure:[NSString stringWithFormat:format, portTag, prototype]];
}

#pragma mark - Helpers

+ (NSString *)_semaphoreErrorLocalizedDescription
{
  return NSLocalizedString(@"Semaphore Error", @"");
}

+ (instancetype)_semaphoreErrorWithCode:(DESemaphoreErrorCode)errorCode failure:(NSString *)failure
{
  DEReportWarning(@"DESemaphoreReaderError: %@", failure);

  NSDictionary *userInfo = @{
    NSLocalizedDescriptionKey : [self _semaphoreErrorLocalizedDescription],
    NSLocalizedRecoverySuggestionErrorKey : failure,
  };

  return [NSError errorWithDomain:kDESemaphoreErrorDomain code:errorCode userInfo:userInfo];
}

@end
