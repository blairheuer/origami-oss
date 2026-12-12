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

#import <CoreGraphics/CGBase.h>
#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Model representing the current progress of the publish.
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEComponentLibraryPublisherProgressModel : NSObject <NSCopying>

/**
 * Float percentage from 0.0 to 1.0.
 */
@property (nonatomic, readonly) CGFloat progress;
/**
 * A more human-readable version of the percentage. For example, this value might be "95.0", which means 95 percent. The progress property would be 0.95.
 */
@property (nonatomic, readonly, copy) NSString *humanReadableProgress;
/**
 * Title of the current operation that is in progress. For example, this might be "Uploading components" or "Publishing library details"
 */
@property (nonatomic, readonly, copy) NSString *titleString;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithProgress:(CGFloat)progress
           humanReadableProgress:(NSString *)humanReadableProgress
                     titleString:(NSString *)titleString NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
