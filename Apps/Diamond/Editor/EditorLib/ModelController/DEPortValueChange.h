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
#import <Utils/DDefines.h>

@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/// How the static value of a port differs between two revisions. A nil value means the port had no static value.
D_FINAL_CLASS
@interface DEPortValueChange : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPortID:(DEIdentifier)portID
                   valueBefore:(nullable DEValue *)valueBefore
                    valueAfter:(nullable DEValue *)valueAfter NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) DEIdentifier portID;
@property (nullable, nonatomic, readonly) DEValue *valueBefore;
@property (nullable, nonatomic, readonly) DEValue *valueAfter;

@end

NS_ASSUME_NONNULL_END
