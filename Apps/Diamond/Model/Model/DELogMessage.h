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

#import <Model/DEEngineTypes.h>
#import <Utils/DDefines.h>

@class DEPatchIndexPathModel;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DELogMessage : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DEPatchIndexPathModel *patchPath;
@property (nonatomic, readonly, copy) NSString *message;
@property (nullable, nonatomic, readonly, copy) NSString *value;
@property (nonatomic, readonly) DELogType logType;
/// The evaluation frame that logged it, or 0 when unknown.
@property (nonatomic, readonly) int64_t frame;
/// Seconds since the prototype started, at that frame.
@property (nonatomic, readonly) NSTimeInterval time;
/// The loop index of a looped value, or -1.
@property (nonatomic, readonly) int64_t loopIndex;
/// The engine type of a logged value, for example "IMAGE", or nil.
@property (nullable, nonatomic, readonly, copy) NSString *valueType;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath
                          message:(NSString *)message
                            value:(nullable NSString *)value
                          logType:(DELogType)logType NS_SWIFT_NONISOLATED;

- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath
                          message:(NSString *)message
                            value:(nullable NSString *)value
                          logType:(DELogType)logType
                            frame:(int64_t)frame
                             time:(NSTimeInterval)time
                        loopIndex:(int64_t)loopIndex
                        valueType:(nullable NSString *)valueType NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
