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

#import <Model/DEIdentifier.h>

typedef NS_ENUM(NSInteger, DESemaphoreErrorCode) {
  DESemaphoreErrorCodeInitFailed = 1,
  DESemaphoreErrorCodeVersionBelowMinimum,
  DESemaphoreErrorCodeVersionAboveMaximum,
  DESemaphoreErrorCodeVersionMissing,
  DESemaphoreErrorCodeNoSemaphoreData,
  DESemaphoreErrorCodeUnsupportedCommand,
  DESemaphoreErrorCodeUnableToGetSemaphoreFromPasteboard,
  DESemaphoreErrorCodePatchUnavailable,

  DESemaphoreErrorCodeImageInvalidIdentifier,
  DESemaphoreErrorCodeImageDataMissing,
  DESemaphoreErrorCodeImageDecodingFailed,
  DESemaphoreErrorCodeImageDownloadFailed,
  DESemaphoreErrorCodeImageNotProvided,
  DESemaphoreErrorCodeImageWithIdentifierNotFound,
  DESemaphoreErrorCodeImageUploadToEngineFailed,

  DESemaphoreErrorCodeMissingLayerKeyPath,
  DESemaphoreErrorCodeInvalidValueForLayerKeyPath,
  DESemaphoreErrorCodeNoPortWithTagOnPatchWithPrototype,
};

@interface NSError (DESemaphoreError)

#pragma mark - General

+ (instancetype)semaphoreErrorInitFailed;
+ (instancetype)semaphoreErrorVersion:(NSString *)version belowMinimum:(NSString *)minimum;
+ (instancetype)semaphoreErrorVersion:(NSString *)version aboveMaximum:(NSString *)maximum;
+ (instancetype)semaphoreErrorVersionMissing;
+ (instancetype)semaphoreErrorNoSemaphoreData;
+ (instancetype)semaphoreErrorUnsupportedCommand:(NSString *)command;
+ (instancetype)semaphoreErrorUnableToGetSemaphoreFromPasteboard;
+ (instancetype)semaphoreErrorPatchUnavailable:(NSString *)prototype;

#pragma mark - Images

+ (instancetype)semaphoreErrorImageInvalidIdentifier:(id)rawValue;
+ (instancetype)semaphoreErrorImageDecodingFailed;
+ (instancetype)semaphoreErrorImageDownloadFailed;
+ (instancetype)semaphoreErrorImageNotProvided;
+ (instancetype)semaphoreErrorImageWithIdentifierNotFound:(NSString *)identifier;
+ (instancetype)semaphoreErrorImageUploadToEngineFailed;

#pragma mark - Layers

+ (instancetype)semaphoreErrorMissingLayerKeyPath:(NSString *)layerKeyPath;
+ (instancetype)semaphoreErrorInvalidValue:(NSString *)value forLayerKeyPath:(NSString *)layerKeyPath;
+ (instancetype)semaphoreErrorNoPortWithTag:(DEIdentifier)portTag onPatchWithPrototype:(NSString *)prototype;

@end
