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

extern NSString *const DEAIGenerationConnectionOptionBaseURL;

@interface DEAIGenerationPaletteEntry : NSObject

@property (nonatomic, readonly, copy) NSString *entryID;
@property (nonatomic, readonly, copy) DEAIGenerationProviderIdentifier providerID;
@property (nonatomic, readonly, copy) NSString *displayName;
// Connection state is row-owned and survives provider switches.
@property (nullable, nonatomic, readonly, copy) NSString *credentialIdentifier;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSString *> *connectionOptions;
// Hosted discovered-model state is separate from the local manual model.
@property (nullable, nonatomic, readonly, copy) DEAIGenerationProviderIdentifier hostedModelProviderID;
@property (nonatomic, readonly, copy) NSArray<NSString *> *discoveredModels;
@property (nonatomic, readonly, copy) NSArray<NSString *> *enabledModels;
@property (nullable, nonatomic, readonly, copy) NSString *defaultModel;
@property (nullable, nonatomic, readonly, copy) NSString *manualModel;
@property (nonatomic, readonly, getter=isEnabled) BOOL enabled;
@property (nonatomic, readonly, copy) NSArray<NSString *> *activeDiscoveredModels;
@property (nonatomic, readonly, copy) NSArray<NSString *> *activeEnabledModels;
@property (nullable, nonatomic, readonly, copy) NSString *activeDefaultModel;

D_INIT_AND_NEW_UNAVAILABLE;

+ (nullable instancetype)entryWithJSONObject:(id)jsonObject;

- (instancetype)initWithEntryID:(NSString *)entryID
                     providerID:(DEAIGenerationProviderIdentifier)providerID
                    displayName:(NSString *)displayName
           credentialIdentifier:(nullable NSString *)credentialIdentifier
              connectionOptions:(NSDictionary<NSString *, NSString *> *)connectionOptions
          hostedModelProviderID:(nullable DEAIGenerationProviderIdentifier)hostedModelProviderID
               discoveredModels:(NSArray<NSString *> *)discoveredModels
                  enabledModels:(NSArray<NSString *> *)enabledModels
                   defaultModel:(nullable NSString *)defaultModel
                    manualModel:(nullable NSString *)manualModel
                        enabled:(BOOL)enabled NS_DESIGNATED_INITIALIZER;

- (NSDictionary<NSString *, id> *)jsonObjectRepresentation;

@end

NS_ASSUME_NONNULL_END
