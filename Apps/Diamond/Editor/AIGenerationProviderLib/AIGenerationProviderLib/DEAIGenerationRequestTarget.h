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

#import <AIGenerationProviderLib/DEAIGenerationProviderDescriptor.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEAIGenerationRequestTargetKind) {
  // A target injected by a DEAIGenerationRequestTargetProvider rather than a
  // user-configured palette entry.
  DEAIGenerationRequestTargetKindStandalone,
  DEAIGenerationRequestTargetKindPaletteModel,
};

@interface DEAIGenerationRequestTarget : NSObject

@property (nonatomic, readonly) DEAIGenerationRequestTargetKind kind;
@property (nonatomic, readonly, copy) DEAIGenerationProviderIdentifier providerID;
@property (nullable, nonatomic, readonly, copy) NSString *entryID;
@property (nullable, nonatomic, readonly, copy) NSString *model;
@property (nonatomic, readonly, copy) NSString *groupDisplayName;
@property (nonatomic, readonly, copy) NSString *itemDisplayName;
@property (nonatomic, readonly, copy) NSString *displayName;

D_INIT_AND_NEW_UNAVAILABLE;

- (instancetype)initWithProviderID:(DEAIGenerationProviderIdentifier)providerID
                           entryID:(nullable NSString *)entryID
                             model:(nullable NSString *)model
                              kind:(DEAIGenerationRequestTargetKind)kind
                  groupDisplayName:(NSString *)groupDisplayName
                   itemDisplayName:(NSString *)itemDisplayName
                       displayName:(NSString *)displayName NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
