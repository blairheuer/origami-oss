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

#import <AppKit/AppKit.h>
#import <DYLayout/DYViewProtocol.h>
#import <OEXTokenField/OEXTokenField.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 A wrapper for NSTokenField that has its one delegate.
 */
@interface DEFormTokenField : OEXTokenField <DYViewProtocol>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTokens:(NSArray<NSString *> *)tokens
                   placeholder:(NSString *)placeholder
                      onChange:(void (^)(NSArray<NSString *> *))onChange NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateTokens:(NSArray<NSString *> *)tokens;

@end

NS_ASSUME_NONNULL_END
