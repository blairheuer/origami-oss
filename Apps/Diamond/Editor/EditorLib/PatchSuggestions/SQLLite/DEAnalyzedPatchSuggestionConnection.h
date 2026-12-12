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

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEAnalyzedPatchSuggestionConnection : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *fromPatchPrototype;
@property (nonatomic, readonly) NSUInteger fromPatchBuiltin;
@property (nonatomic, readonly) NSInteger fromPatchType;
@property (nonatomic, readonly) NSInteger fromPatchSubtype;
@property (nonatomic, readonly) NSUInteger outputPortType;
@property (nonatomic, readonly) NSInteger outputPortSubtype;
@property (nonatomic, readonly) NSUInteger outputPortTag;
@property (nonatomic, readonly, copy) NSString *toPatchPrototype;
@property (nonatomic, readonly) NSUInteger toPatchBuiltin;
@property (nonatomic, readonly) NSInteger toPatchType;
@property (nonatomic, readonly) NSInteger toPatchSubtype;
@property (nonatomic, readonly) NSUInteger inputPortType;
@property (nonatomic, readonly) NSInteger inputPortSubtype;
@property (nonatomic, readonly) NSUInteger inputPortTag;
@property (nonatomic, readonly) NSUInteger countOfIdenticalConnections;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFromPatchPrototype:(NSString *)fromPatchPrototype
                          fromPatchBuiltin:(NSUInteger)fromPatchBuiltin
                             fromPatchType:(NSInteger)fromPatchType
                          fromPatchSubtype:(NSInteger)fromPatchSubtype
                            outputPortType:(NSUInteger)outputPortType
                         outputPortSubtype:(NSInteger)outputPortSubtype
                             outputPortTag:(NSUInteger)outputPortTag
                          toPatchPrototype:(NSString *)toPatchPrototype
                            toPatchBuiltin:(NSUInteger)toPatchBuiltin
                               toPatchType:(NSInteger)toPatchType
                            toPatchSubtype:(NSInteger)toPatchSubtype
                             inputPortType:(NSUInteger)inputPortType
                          inputPortSubtype:(NSInteger)inputPortSubtype
                              inputPortTag:(NSUInteger)inputPortTag
               countOfIdenticalConnections:(NSUInteger)countOfIdenticalConnections NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
