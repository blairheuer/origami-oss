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

#import "DEAIGenerationSettings.h"

#import <AIGenerationCore/DEAIGenerationRequestTargetProviderRegistry.h>
#import <AIGenerationProviderLib/DEAIGenerationPaletteEntry.h>
#import <AIGenerationProviderLib/DEAIGenerationProviderDescriptor.h>
#import <AIGenerationProviderLib/DEAIGenerationRequestTarget.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDefaultPaletteJSONString = @"[]";

static NSString *_Nullable DECanonicalAIGenerationBaseURLString(NSString *baseURLString)
{
  if (baseURLString.length == 0) {
    return nil;
  }

  NSURLComponents *components = nil;
  if ([baseURLString containsString:@"://"]) {
    components = [NSURLComponents componentsWithString:baseURLString];
  } else {
    components = [NSURLComponents componentsWithString:[@"http://" stringByAppendingString:baseURLString]];
  }

  if (components.host.length == 0) {
    return baseURLString;
  }

  if ([components.host isEqualToString:@"localhost"]) {
    components.host = @"127.0.0.1";
  }

  return components.string ?: baseURLString;
}

static DEAIGenerationPaletteEntry *DENormalizedPaletteEntry(DEAIGenerationPaletteEntry *entry)
{
  NSMutableDictionary<NSString *, NSString *> *connectionOptions = [entry.connectionOptions mutableCopy];
  if ([entry.providerID isEqualToString:DEAIGenerationProviderIdentifierOpenAICompatibleLocal]) {
    NSString *const existingBaseURL = entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL];
    NSString *const canonicalBaseURL = DECanonicalAIGenerationBaseURLString(existingBaseURL);
    if (canonicalBaseURL.length > 0) {
      connectionOptions[DEAIGenerationConnectionOptionBaseURL] = canonicalBaseURL;
    } else {
      [connectionOptions removeObjectForKey:DEAIGenerationConnectionOptionBaseURL];
    }
  }

  DEAIGenerationProviderIdentifier hostedModelProviderID = entry.hostedModelProviderID;
  NSArray<NSString *> *discoveredModels = entry.discoveredModels;
  NSArray<NSString *> *enabledModels = entry.enabledModels;
  NSString *defaultModel = entry.defaultModel;
  if (enabledModels.count == 0) {
    defaultModel = nil;
  } else if (defaultModel.length == 0 || ![enabledModels containsObject:defaultModel]) {
    defaultModel = enabledModels.firstObject;
  }

  NSString *manualModel = entry.manualModel;
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:entry.providerID];
  if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    if (entry.hostedModelProviderID.length == 0) {
      if (manualModel.length == 0) {
        manualModel = defaultModel.length > 0 ? defaultModel : enabledModels.firstObject;
      }
      hostedModelProviderID = nil;
      discoveredModels = @[];
      enabledModels = @[];
      defaultModel = nil;
    }
  } else if (descriptor != nil && hostedModelProviderID.length == 0) {
    hostedModelProviderID = entry.providerID;
  }

  return [[DEAIGenerationPaletteEntry alloc] initWithEntryID:entry.entryID
                                                  providerID:entry.providerID
                                                 displayName:entry.displayName
                                        credentialIdentifier:entry.credentialIdentifier
                                           connectionOptions:connectionOptions
                                       hostedModelProviderID:hostedModelProviderID
                                            discoveredModels:discoveredModels
                                               enabledModels:enabledModels
                                                defaultModel:defaultModel
                                                 manualModel:manualModel
                                                     enabled:entry.isEnabled];
}

static NSArray<DEAIGenerationPaletteEntry *> *
DENormalizedPaletteEntriesCountPreserving(NSArray<DEAIGenerationPaletteEntry *> *paletteEntries)
{
  NSMutableArray<DEAIGenerationPaletteEntry *> *entries = [NSMutableArray new];
  for (DEAIGenerationPaletteEntry *entry in paletteEntries) {
    [entries addObject:DENormalizedPaletteEntry(entry)];
  }
  return [entries copy];
}

static BOOL DEOptionalAIGenerationStringsEqual(NSString *_Nullable lhs, NSString *_Nullable rhs)
{
  if (lhs == rhs) {
    return YES;
  }
  if (lhs == nil || rhs == nil) {
    return NO;
  }
  return [lhs isEqualToString:rhs];
}

@implementation DEAIGenerationSettings

+ (instancetype)sharedSettings
{
  static DEAIGenerationSettings *sharedSettings;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedSettings = [[self alloc] _init];
  });
  return sharedSettings;
}

- (instancetype)_init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  return self;
}

- (NSArray<DEAIGenerationPaletteEntry *> *)paletteEntries
{
  NSString *storedJSON = DEPreferences.origamiAIGenerationPaletteJSON;
  if (storedJSON.length == 0) {
    storedJSON = kDefaultPaletteJSONString;
  }

  NSData *data = [storedJSON dataUsingEncoding:NSUTF8StringEncoding];
  if (!data) {
    return @[];
  }

  JSONArr *rawEntries = DESafeArray([NSJSONSerialization JSONObjectWithData:data options:0 error:nil]);
  if (!rawEntries) {
    return @[];
  }

  NSMutableArray<DEAIGenerationPaletteEntry *> *entries = [NSMutableArray new];
  for (id rawEntry in rawEntries) {
    DEAIGenerationPaletteEntry *entry = [DEAIGenerationPaletteEntry entryWithJSONObject:rawEntry];
    if (entry) {
      [entries addObject:entry];
    }
  }
  return DENormalizedPaletteEntriesCountPreserving(entries);
}

- (void)setPaletteEntries:(NSArray<DEAIGenerationPaletteEntry *> *)paletteEntries
{
  NSArray<DEAIGenerationPaletteEntry *> *const normalizedEntries =
    DENormalizedPaletteEntriesCountPreserving(paletteEntries);
  NSMutableArray<JSONObj *> *rawEntries = [NSMutableArray new];
  for (DEAIGenerationPaletteEntry *entry in normalizedEntries) {
    [rawEntries addObject:entry.jsonObjectRepresentation];
  }

  NSData *data = [NSJSONSerialization dataWithJSONObject:rawEntries options:0 error:nil];
  NSString *storedJSON = kDefaultPaletteJSONString;
  if (data != nil) {
    NSString *const encodedJSON = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (encodedJSON.length > 0) {
      storedJSON = encodedJSON;
    }
  }
  DEPreferences.origamiAIGenerationPaletteJSON = storedJSON;
}

- (nullable DEAIGenerationPaletteEntry *)paletteEntryWithID:(NSString *)entryID
{
  for (DEAIGenerationPaletteEntry *entry in self.paletteEntries) {
    if ([entry.entryID isEqualToString:entryID]) {
      return entry;
    }
  }
  return nil;
}

- (NSArray<DEAIGenerationRequestTarget *> *)requestTargets
{
  NSMutableArray<DEAIGenerationRequestTarget *> *targets = [NSMutableArray new];
  // Standalone targets contributed by registered providers sort first.
  [targets addObjectsFromArray:[[DEAIGenerationRequestTargetProviderRegistry sharedRegistry] standaloneRequestTargets]];

  for (DEAIGenerationPaletteEntry *entry in self.paletteEntries) {
    DEAIGenerationProviderDescriptor *const descriptor =
      [DEAIGenerationProviderDescriptor descriptorWithIdentifier:entry.providerID];
    if (!descriptor || !entry.isEnabled || ![self _isPaletteEntryConfigured:entry descriptor:descriptor]) {
      continue;
    }

    NSString *const groupDisplayName = entry.displayName.length > 0 ? entry.displayName : descriptor.displayName;
    for (NSString *model in [self _orderedModelsForEntry:entry]) {
      NSString *const displayName =
        [NSString stringWithFormat:NSLocalizedString(@"%@ - %@", @"AI generation request target display name"),
                                   groupDisplayName,
                                   model];
      [targets
        addObject:[[DEAIGenerationRequestTarget alloc] initWithProviderID:entry.providerID
                                                                  entryID:entry.entryID
                                                                    model:model
                                                                     kind:DEAIGenerationRequestTargetKindPaletteModel
                                                         groupDisplayName:groupDisplayName
                                                          itemDisplayName:model
                                                              displayName:displayName]];
    }
  }

  return [targets copy];
}

- (nullable DEAIGenerationRequestTarget *)selectedRequestTarget
{
  NSArray<DEAIGenerationRequestTarget *> *const requestTargets = self.requestTargets;
  if (requestTargets.count == 0) {
    return nil;
  }

  NSString *const selectedProviderID = DEPreferences.origamiAIGenerationSelectedProviderID;
  NSString *const selectedEntryID = DEPreferences.origamiAIGenerationSelectedEntryID;
  NSString *const selectedModel = DEPreferences.origamiAIGenerationSelectedModel;

  NSMutableArray<DEAIGenerationRequestTarget *> *providerMatches = [NSMutableArray new];
  NSMutableArray<DEAIGenerationRequestTarget *> *providerAndModelMatches = [NSMutableArray new];
  for (DEAIGenerationRequestTarget *target in requestTargets) {
    // Standalone (injected) targets carry no palette entry or model, so they are
    // matched by provider id alone.
    if (target.kind == DEAIGenerationRequestTargetKindStandalone) {
      if ([target.providerID isEqualToString:selectedProviderID]) {
        return target;
      }
      continue;
    }

    if ([target.providerID isEqualToString:selectedProviderID] &&
        DEOptionalAIGenerationStringsEqual(target.entryID, selectedEntryID) &&
        DEOptionalAIGenerationStringsEqual(target.model, selectedModel)) {
      return target;
    }

    if ([target.providerID isEqualToString:selectedProviderID]) {
      [providerMatches addObject:target];
      if (DEOptionalAIGenerationStringsEqual(target.model, selectedModel)) {
        [providerAndModelMatches addObject:target];
      }
    }
  }

  DEAIGenerationRequestTarget *recoveredTarget = nil;
  if (providerAndModelMatches.count == 1) {
    recoveredTarget = providerAndModelMatches.firstObject;
  } else if (providerMatches.count > 0) {
    recoveredTarget = providerMatches.firstObject;
  }
  if (!recoveredTarget) {
    // Standalone targets sort first, so this prefers an injected provider when
    // one is present and otherwise falls back to the first palette target.
    recoveredTarget = requestTargets.firstObject;
  }

  // Persist recovery only for palette targets; a standalone selection is matched
  // by provider id and has no entry/model to rewrite.
  if (recoveredTarget != nil && recoveredTarget.kind != DEAIGenerationRequestTargetKindStandalone) {
    if (![recoveredTarget.providerID isEqualToString:selectedProviderID] ||
        !DEOptionalAIGenerationStringsEqual(recoveredTarget.entryID, selectedEntryID) ||
        !DEOptionalAIGenerationStringsEqual(recoveredTarget.model, selectedModel)) {
      [self selectRequestTarget:recoveredTarget];
    }
  }

  return recoveredTarget;
}

- (void)selectRequestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
{
  if (!requestTarget) {
    DEPreferences.origamiAIGenerationSelectedProviderID = @"";
    DEPreferences.origamiAIGenerationSelectedEntryID = @"";
    DEPreferences.origamiAIGenerationSelectedModel = @"";
    return;
  }

  DEAIGenerationRequestTarget *const selectedTarget = requestTarget;
  NSString *selectedEntryID = selectedTarget.entryID;
  if (selectedEntryID == nil) {
    selectedEntryID = @"";
  }
  NSString *selectedModel = selectedTarget.model;
  if (selectedModel == nil) {
    selectedModel = @"";
  }

  DEPreferences.origamiAIGenerationSelectedProviderID = selectedTarget.providerID;
  DEPreferences.origamiAIGenerationSelectedEntryID = selectedEntryID;
  DEPreferences.origamiAIGenerationSelectedModel = selectedModel;

  if (selectedEntryID.length > 0 && selectedModel.length > 0) {
    [self _setDefaultModel:selectedModel forEntryID:selectedEntryID];
  }
}

- (BOOL)_isPaletteEntryConfigured:(DEAIGenerationPaletteEntry *)entry
                       descriptor:(DEAIGenerationProviderDescriptor *)descriptor
{
  if (entry.activeEnabledModels.count == 0) {
    return NO;
  }

  switch (descriptor.authenticationRequirement) {
    case DEAIGenerationAuthenticationRequirementAPIKey:
      return entry.credentialIdentifier.length > 0;
    case DEAIGenerationAuthenticationRequirementNone:
      if (descriptor.supportsCustomEndpoint) {
        return entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL].length > 0;
      }
      return YES;
    default:
      return NO;
  }
}

- (NSArray<NSString *> *)_orderedModelsForEntry:(DEAIGenerationPaletteEntry *)entry
{
  NSArray<NSString *> *const enabledModels = entry.activeEnabledModels;
  NSString *const defaultModel = entry.activeDefaultModel;
  if (defaultModel.length == 0 || ![enabledModels containsObject:defaultModel]) {
    return enabledModels;
  }

  NSMutableArray<NSString *> *orderedModels = [enabledModels mutableCopy];
  [orderedModels removeObject:defaultModel];
  [orderedModels insertObject:defaultModel atIndex:0];
  return [orderedModels copy];
}

- (void)_setDefaultModel:(NSString *)defaultModel forEntryID:(NSString *)entryID
{
  NSMutableArray<DEAIGenerationPaletteEntry *> *updatedEntries = [NSMutableArray new];
  BOOL didChange = NO;
  for (DEAIGenerationPaletteEntry *entry in self.paletteEntries) {
    DEAIGenerationProviderDescriptor *const descriptor =
      [DEAIGenerationProviderDescriptor descriptorWithIdentifier:entry.providerID];
    if (![entry.entryID isEqualToString:entryID] ||
        descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry ||
        ![entry.activeEnabledModels containsObject:defaultModel]) {
      [updatedEntries addObject:entry];
      continue;
    }

    if ([entry.activeDefaultModel isEqualToString:defaultModel]) {
      [updatedEntries addObject:entry];
      continue;
    }

    [updatedEntries addObject:[[DEAIGenerationPaletteEntry alloc] initWithEntryID:entry.entryID
                                                                       providerID:entry.providerID
                                                                      displayName:entry.displayName
                                                             credentialIdentifier:entry.credentialIdentifier
                                                                connectionOptions:entry.connectionOptions
                                                            hostedModelProviderID:entry.hostedModelProviderID
                                                                 discoveredModels:entry.discoveredModels
                                                                    enabledModels:entry.enabledModels
                                                                     defaultModel:defaultModel
                                                                      manualModel:entry.manualModel
                                                                          enabled:entry.isEnabled]];
    didChange = YES;
  }

  if (didChange) {
    self.paletteEntries = updatedEntries;
  }
}

@end

NS_ASSUME_NONNULL_END
