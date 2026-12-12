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

typedef NSString *DEAIGenerationProviderIdentifier NS_TYPED_ENUM;

extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierUnselected;
extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierAnthropic;
extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierOpenAI;
extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierGoogle;
extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierMuseSpark;
extern DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierOpenAICompatibleLocal;

typedef NS_ENUM(NSUInteger, DEAIGenerationProviderKind) {
  DEAIGenerationProviderKindLocal,
  DEAIGenerationProviderKindExternal,
};

typedef NS_ENUM(NSUInteger, DEAIGenerationAuthenticationRequirement) {
  DEAIGenerationAuthenticationRequirementNone,
  DEAIGenerationAuthenticationRequirementAPIKey,
};

typedef NS_ENUM(NSUInteger, DEAIGenerationModelSelectionBehavior) {
  DEAIGenerationModelSelectionBehaviorProviderDefined,
  DEAIGenerationModelSelectionBehaviorCuratedList,
  DEAIGenerationModelSelectionBehaviorDiscoveredList,
  DEAIGenerationModelSelectionBehaviorManualEntry,
};

@interface DEAIGenerationProviderDescriptor : NSObject

@property (nonatomic, readonly, copy) DEAIGenerationProviderIdentifier providerID;
@property (nonatomic, readonly, copy) NSString *displayName;
@property (nonatomic, readonly) DEAIGenerationProviderKind providerKind;
@property (nonatomic, readonly) DEAIGenerationAuthenticationRequirement authenticationRequirement;
@property (nonatomic, readonly) DEAIGenerationModelSelectionBehavior modelSelectionBehavior;
@property (nonatomic, readonly, getter=supportsCustomEndpoint) BOOL customEndpoint;
@property (nonatomic, readonly, getter=supportsModelDiscovery) BOOL modelDiscovery;
@property (nonatomic, readonly, getter=supportsMultiplePaletteEntries) BOOL multiplePaletteEntries;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSString *> *defaultConnectionOptions;

D_INIT_AND_NEW_UNAVAILABLE;

+ (NSArray<DEAIGenerationProviderDescriptor *> *)builtInProviderDescriptors;
+ (nullable instancetype)descriptorWithIdentifier:(DEAIGenerationProviderIdentifier)providerID;

- (instancetype)initWithProviderID:(DEAIGenerationProviderIdentifier)providerID
                       displayName:(NSString *)displayName
                      providerKind:(DEAIGenerationProviderKind)providerKind
         authenticationRequirement:(DEAIGenerationAuthenticationRequirement)authenticationRequirement
            modelSelectionBehavior:(DEAIGenerationModelSelectionBehavior)modelSelectionBehavior
            supportsCustomEndpoint:(BOOL)supportsCustomEndpoint
            supportsModelDiscovery:(BOOL)supportsModelDiscovery
    supportsMultiplePaletteEntries:(BOOL)supportsMultiplePaletteEntries
          defaultConnectionOptions:(NSDictionary<NSString *, NSString *> *)defaultConnectionOptions
  NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
