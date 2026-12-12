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

NS_ASSUME_NONNULL_BEGIN

@class DEPatchLibraryMain;

D_FINAL_CLASS
@interface DEPatchSuggestionModel : NSObject <NSCopying>

@property (nonatomic, readonly) DEIdentifier identifier;
@property (nonatomic, readonly, copy) DEPatchLibraryMain *suggestedPatch;
@property (nonatomic, readonly, copy) NSString *suggestionTitle;
@property (nullable, nonatomic, readonly, copy) NSString *suggestionSubtitle;
@property (nullable, nonatomic, readonly, copy) id context;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                    suggestedPatch:(DEPatchLibraryMain *)suggestedPatch
                   suggestionTitle:(NSString *)suggestionTitle
                suggestionSubtitle:(nullable NSString *)suggestionSubtitle
                           context:(nullable id)context NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
