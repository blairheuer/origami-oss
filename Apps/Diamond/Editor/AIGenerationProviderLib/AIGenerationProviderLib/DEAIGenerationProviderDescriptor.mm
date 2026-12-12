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

#import "DEAIGenerationProviderDescriptor.h"

#import "DEAIGenerationPaletteEntry.h"

NS_ASSUME_NONNULL_BEGIN

DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierUnselected = @"unselected";
DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierAnthropic = @"anthropic";
DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierOpenAI = @"openai";
DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierGoogle = @"google";
DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierMuseSpark = @"muse_spark";
DEAIGenerationProviderIdentifier const DEAIGenerationProviderIdentifierOpenAICompatibleLocal =
  @"openai_compatible_local";

static NSString *const kDefaultLocalModelURL = @"http://127.0.0.1:11434";

@implementation DEAIGenerationProviderDescriptor

+ (NSArray<DEAIGenerationProviderDescriptor *> *)builtInProviderDescriptors
{
  static NSArray<DEAIGenerationProviderDescriptor *> *descriptors;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableArray<DEAIGenerationProviderDescriptor *> *mutableDescriptors = [NSMutableArray new];
    [mutableDescriptors addObjectsFromArray:@[
      [[self alloc] initWithProviderID:DEAIGenerationProviderIdentifierOpenAI
                           displayName:NSLocalizedString(@"OpenAI (GPT)", @"AI generation provider display name")
                          providerKind:DEAIGenerationProviderKindExternal
             authenticationRequirement:DEAIGenerationAuthenticationRequirementAPIKey
                modelSelectionBehavior:DEAIGenerationModelSelectionBehaviorDiscoveredList
                supportsCustomEndpoint:NO
                supportsModelDiscovery:YES
        supportsMultiplePaletteEntries:YES
              defaultConnectionOptions:@ {}],
      [[self alloc] initWithProviderID:DEAIGenerationProviderIdentifierAnthropic
                           displayName:NSLocalizedString(@"Anthropic (Claude)", @"AI generation provider display name")
                          providerKind:DEAIGenerationProviderKindExternal
             authenticationRequirement:DEAIGenerationAuthenticationRequirementAPIKey
                modelSelectionBehavior:DEAIGenerationModelSelectionBehaviorDiscoveredList
                supportsCustomEndpoint:NO
                supportsModelDiscovery:YES
        supportsMultiplePaletteEntries:YES
              defaultConnectionOptions:@ {}],
      [[self alloc] initWithProviderID:DEAIGenerationProviderIdentifierGoogle
                           displayName:NSLocalizedString(@"Google (Gemini)", @"AI generation provider display name")
                          providerKind:DEAIGenerationProviderKindExternal
             authenticationRequirement:DEAIGenerationAuthenticationRequirementAPIKey
                modelSelectionBehavior:DEAIGenerationModelSelectionBehaviorDiscoveredList
                supportsCustomEndpoint:NO
                supportsModelDiscovery:YES
        supportsMultiplePaletteEntries:YES
              defaultConnectionOptions:@ {}],
      [[self alloc] initWithProviderID:DEAIGenerationProviderIdentifierMuseSpark
                           displayName:NSLocalizedString(@"Muse Spark", @"AI generation provider display name")
                          providerKind:DEAIGenerationProviderKindExternal
             authenticationRequirement:DEAIGenerationAuthenticationRequirementAPIKey
                modelSelectionBehavior:DEAIGenerationModelSelectionBehaviorDiscoveredList
                supportsCustomEndpoint:NO
                supportsModelDiscovery:YES
        supportsMultiplePaletteEntries:YES
              defaultConnectionOptions:@ {}],
      [[self alloc] initWithProviderID:DEAIGenerationProviderIdentifierOpenAICompatibleLocal
                           displayName:NSLocalizedString(@"Local (Ollama)", @"AI generation provider display name")
                          providerKind:DEAIGenerationProviderKindLocal
             authenticationRequirement:DEAIGenerationAuthenticationRequirementNone
                modelSelectionBehavior:DEAIGenerationModelSelectionBehaviorManualEntry
                supportsCustomEndpoint:YES
                supportsModelDiscovery:NO
        supportsMultiplePaletteEntries:YES
              defaultConnectionOptions:@ {
                DEAIGenerationConnectionOptionBaseURL : kDefaultLocalModelURL,
              }],
    ]];
    descriptors = [mutableDescriptors copy];
  });
  return descriptors;
}

+ (nullable instancetype)descriptorWithIdentifier:(DEAIGenerationProviderIdentifier)providerID
{
  for (DEAIGenerationProviderDescriptor *descriptor in self.builtInProviderDescriptors) {
    if ([descriptor.providerID isEqualToString:providerID]) {
      return descriptor;
    }
  }
  return nil;
}

- (instancetype)initWithProviderID:(DEAIGenerationProviderIdentifier)providerID
                       displayName:(NSString *)displayName
                      providerKind:(DEAIGenerationProviderKind)providerKind
         authenticationRequirement:(DEAIGenerationAuthenticationRequirement)authenticationRequirement
            modelSelectionBehavior:(DEAIGenerationModelSelectionBehavior)modelSelectionBehavior
            supportsCustomEndpoint:(BOOL)supportsCustomEndpoint
            supportsModelDiscovery:(BOOL)supportsModelDiscovery
    supportsMultiplePaletteEntries:(BOOL)supportsMultiplePaletteEntries
          defaultConnectionOptions:(NSDictionary<NSString *, NSString *> *)defaultConnectionOptions
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _providerID = [providerID copy];
  _displayName = [displayName copy];
  _providerKind = providerKind;
  _authenticationRequirement = authenticationRequirement;
  _modelSelectionBehavior = modelSelectionBehavior;
  _customEndpoint = supportsCustomEndpoint;
  _modelDiscovery = supportsModelDiscovery;
  _multiplePaletteEntries = supportsMultiplePaletteEntries;
  _defaultConnectionOptions = [defaultConnectionOptions copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
