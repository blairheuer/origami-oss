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

#import "DEAIGenerationPaletteEntry.h"

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kEntryIDKey = @"entryID";
static NSString *const kProviderIDKey = @"providerID";
static NSString *const kDisplayNameKey = @"displayName";
static NSString *const kCredentialIdentifierKey = @"credentialIdentifier";
static NSString *const kConnectionOptionsKey = @"connectionOptions";
static NSString *const kHostedModelProviderIDKey = @"hostedModelProviderID";
static NSString *const kDiscoveredModelsKey = @"discoveredModels";
static NSString *const kEnabledModelsKey = @"enabledModels";
static NSString *const kDefaultModelKey = @"defaultModel";
static NSString *const kManualModelKey = @"manualModel";
static NSString *const kEnabledKey = @"enabled";

NSString *const DEAIGenerationConnectionOptionBaseURL = @"baseURL";

@implementation DEAIGenerationPaletteEntry

+ (nullable instancetype)entryWithJSONObject:(id)jsonObject
{
  JSONObj *dictionary = DESafeDictionary(jsonObject);
  NSString *providerIdentifier = DESafeString(dictionary[kProviderIDKey]);
  NSString *entryID = DESafeString(dictionary[kEntryIDKey]);
  if (entryID.length == 0 || providerIdentifier.length == 0) {
    return nil;
  }

  NSString *displayName = DESafeString(dictionary[kDisplayNameKey]);
  if (displayName == nil) {
    displayName = @"";
  }
  NSString *credentialIdentifier = DESafeString(dictionary[kCredentialIdentifierKey]);
  JSONObj *rawConnectionOptions = DESafeDictionary(dictionary[kConnectionOptionsKey]);
  NSMutableDictionary<NSString *, NSString *> *connectionOptions = [NSMutableDictionary new];
  [rawConnectionOptions enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
    NSString *safeKey = DESafeString(key);
    NSString *safeValue = DESafeString(value);
    if (safeKey.length > 0 && safeValue.length > 0) {
      connectionOptions[safeKey] = safeValue;
    }
  }];

  NSArray<NSString *> *enabledModels = DESafelyExtractKeyWithArrayOfStrings(dictionary, kEnabledModelsKey);
  if (enabledModels == nil) {
    enabledModels = @[];
  }
  NSArray<NSString *> *discoveredModels = DESafelyExtractKeyWithArrayOfStrings(dictionary, kDiscoveredModelsKey);
  if (discoveredModels == nil) {
    discoveredModels = enabledModels;
  }
  NSString *hostedModelProviderID = DESafeString(dictionary[kHostedModelProviderIDKey]);
  NSString *defaultModel = DESafeString(dictionary[kDefaultModelKey]);
  NSString *manualModel = DESafeString(dictionary[kManualModelKey]);
  BOOL enabled = dictionary[kEnabledKey] == nil ? YES : DESafeBool(dictionary[kEnabledKey]);

  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:providerIdentifier];
  if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    if (hostedModelProviderID.length == 0) {
      if (manualModel.length == 0) {
        manualModel = defaultModel.length > 0 ? defaultModel : enabledModels.firstObject;
      }
      discoveredModels = @[];
      enabledModels = @[];
      defaultModel = nil;
    }
  } else if (descriptor != nil && hostedModelProviderID.length == 0) {
    hostedModelProviderID = providerIdentifier;
  }

  return [[self alloc] initWithEntryID:entryID
                            providerID:providerIdentifier
                           displayName:displayName
                  credentialIdentifier:credentialIdentifier
                     connectionOptions:connectionOptions
                 hostedModelProviderID:hostedModelProviderID
                      discoveredModels:discoveredModels
                         enabledModels:enabledModels
                          defaultModel:defaultModel
                           manualModel:manualModel
                               enabled:enabled];
}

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
                        enabled:(BOOL)enabled
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _entryID = [entryID copy];
  _providerID = [providerID copy];
  _displayName = [displayName copy];
  _credentialIdentifier = [credentialIdentifier copy];
  _connectionOptions = [connectionOptions copy];
  _hostedModelProviderID = [hostedModelProviderID copy];
  _discoveredModels = [discoveredModels copy];
  _enabledModels = [enabledModels copy];
  _defaultModel = [defaultModel copy];
  _manualModel = [manualModel copy];
  _enabled = enabled;
  return self;
}

- (NSArray<NSString *> *)activeDiscoveredModels
{
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:self.providerID];
  if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    return @[];
  }
  if (![self.hostedModelProviderID isEqualToString:self.providerID]) {
    return @[];
  }
  return self.discoveredModels;
}

- (NSArray<NSString *> *)activeEnabledModels
{
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:self.providerID];
  if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    NSString *const manualModel = self.manualModel;
    if (manualModel.length > 0) {
      return @[ manualModel ];
    }
    return @[];
  }
  if (![self.hostedModelProviderID isEqualToString:self.providerID]) {
    return @[];
  }
  return self.enabledModels;
}

- (nullable NSString *)activeDefaultModel
{
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:self.providerID];
  if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    return self.manualModel.length > 0 ? self.manualModel : nil;
  }
  if (![self.hostedModelProviderID isEqualToString:self.providerID]) {
    return nil;
  }
  return self.defaultModel;
}

- (NSDictionary<NSString *, id> *)jsonObjectRepresentation
{
  NSMutableDictionary<NSString *, id> *dictionary = [NSMutableDictionary new];
  dictionary[kEntryIDKey] = self.entryID;
  dictionary[kProviderIDKey] = self.providerID;
  dictionary[kDisplayNameKey] = self.displayName;
  dictionary[kConnectionOptionsKey] = self.connectionOptions;
  dictionary[kDiscoveredModelsKey] = self.discoveredModels;
  dictionary[kEnabledModelsKey] = self.enabledModels;
  dictionary[kEnabledKey] = @(self.enabled);

  if (self.credentialIdentifier.length > 0) {
    dictionary[kCredentialIdentifierKey] = self.credentialIdentifier;
  }
  if (self.hostedModelProviderID.length > 0) {
    dictionary[kHostedModelProviderIDKey] = self.hostedModelProviderID;
  }
  if (self.defaultModel.length > 0) {
    dictionary[kDefaultModelKey] = self.defaultModel;
  }
  if (self.manualModel.length > 0) {
    dictionary[kManualModelKey] = self.manualModel;
  }

  return [dictionary copy];
}

@end

NS_ASSUME_NONNULL_END
