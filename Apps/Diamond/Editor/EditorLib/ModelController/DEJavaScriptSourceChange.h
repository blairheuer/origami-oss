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

#import <Utils/DDefines.h>

@class DEInsertionModel;

NS_ASSUME_NONNULL_BEGIN

/// The change that gives JavaScript patches a new script, or why the script cannot be used.
D_FINAL_CLASS
@interface DEJavaScriptSourceChange : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInsertionModel:(nullable DEInsertionModel *)insertionModel
                          errorMessage:(nullable NSString *)errorMessage NS_DESIGNATED_INITIALIZER;

/// Set unless `errorMessage` is.
@property (nullable, nonatomic, readonly, strong) DEInsertionModel *insertionModel;

@property (nullable, nonatomic, readonly, copy) NSString *errorMessage;

@end

NS_ASSUME_NONNULL_END
