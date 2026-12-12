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

@class DEPatchContainer;
@class DEPatchLibrary;
@class DEPatchLibraryMain;
@class DETypeInfo;
@protocol DEPatchTypeVarianceResolver;

NS_ASSUME_NONNULL_BEGIN

/**
 What a patch suggestions provider may ask the editor about the current document and the patch library.
 */
@protocol DEPatchSuggestionsHost <NSObject>

@property (nullable, nonatomic, readonly) DEPatchContainer *currentContainer;
@property (nonatomic, readonly) id<DEPatchTypeVarianceResolver> typeVarianceResolver;

/// A nil type info returns the default variant.
- (nullable DEPatchLibraryMain *)mainForPrototype:(NSString *)prototype
                                         typeInfo:(nullable DETypeInfo *)typeInfo
                                          library:(DEPatchLibrary *)library;
- (NSString *)nameOfMain:(DEPatchLibraryMain *)main;
- (NSString *)prototypeOfMain:(DEPatchLibraryMain *)main;
- (nullable NSString *)nameOfInputPortWithTag:(NSUInteger)tag onMain:(DEPatchLibraryMain *)main;

@end

NS_ASSUME_NONNULL_END
