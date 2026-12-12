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

#import "DEAIGenerationSettingsViewController.h"

#import <algorithm>

#import <objc/runtime.h>

#import <AIGenerationProviderLib/DEAIGenerationCredentialStore.h>
#import <AIGenerationProviderLib/DEAIGenerationModelDiscoveryService.h>
#import <AIGenerationProviderLib/DEAIGenerationPaletteEntry.h>
#import <AIGenerationProviderLib/DEAIGenerationProviderDescriptor.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYDividerNode.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPopupButton.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYSecureTextField.h>
#import <DYDesktop/DYTabViewProtocol.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEAIGenerationSettings.h>
#import <EditorLib/DEMCPSettingsSection.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static CGFloat const kDEAIGenerationSettingsProviderPopupWidth = 160.;
static CGFloat const kDEAIGenerationSettingsModelsPopupWidth = 180.;
static CGFloat const kDEAIGenerationSettingsFieldHeight = 24.;
static CGFloat const kDEAIGenerationSettingsProvidersMaxHeight = 320.;

static void *kDEAIGenerationEntryIDAssociationKey = &kDEAIGenerationEntryIDAssociationKey;
static void *kDEAIGenerationFieldRoleAssociationKey = &kDEAIGenerationFieldRoleAssociationKey;

typedef NS_ENUM(NSUInteger, DEAIGenerationSettingsFieldRole) {
  DEAIGenerationSettingsFieldRoleCredential,
  DEAIGenerationSettingsFieldRoleEndpoint,
  DEAIGenerationSettingsFieldRoleModel,
};

@interface DEAIGenerationSettingsView : DYContainerView <NSTextFieldDelegate, DYTabViewProtocol>

D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)init;

@end

@implementation DEAIGenerationSettingsViewController

- (instancetype)init
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  self.title = NSLocalizedString(@"AI", @"AI preference pane title");
  return self;
}

- (void)loadView
{
  self.view = [DEAIGenerationSettingsView new];
}

@end

@implementation DEAIGenerationSettingsView {
  DYScrollContainer *_providersRowsScrollContainer;
  DYContainer *_providersRowsContainer;
  DEAIGenerationSettings *_settings;
  DEAIGenerationCredentialStore *_credentialStore;
  DEAIGenerationModelDiscoveryService *_modelDiscoveryService;
  DEMCPSettingsSection *_mcpSection;
  NSMutableArray<DEAIGenerationPaletteEntry *> *_entries;
  BOOL _isReloadingProviderRows;
  BOOL _needsProviderRowsReload;
}

// DYContainerView implements it.
@dynamic root;

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _settings = [DEAIGenerationSettings sharedSettings];
  _credentialStore = [DEAIGenerationCredentialStore sharedStore];
  _modelDiscoveryService = [[DEAIGenerationModelDiscoveryService alloc] init];
  [self _reloadEntriesFromSettings];

  [self _setupViews];

  return self;
}

- (void)viewDidMoveToWindow
{
  [super viewDidMoveToWindow];
  [self _reloadEntriesFromSettings];
  [self _reloadProviderRows];
  [_mcpSection reload];
}

- (void)_setupViews
{
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTop;
  self.root.paddings = [DYEdgeInsets Same:20.];
  self.root.verticalSpacing = [DYSpacing Fixed:12.];

  _mcpSection = [DEMCPSettingsSection new];
  [self.root addChild:_mcpSection.node];
  [self.root addChild:[DYDividerNode horizontalDividerWithColor:[NSColor separatorColor]]];

  [self.root addChild:[self _noteNodeWithString:[self _privacyNoticeText]]];

  DYContainer *const providersSection = [DYContainer newWithView:[DYView new]];
  providersSection.direction = DYContainerDirectionVertical;
  providersSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  providersSection.verticalSpacing = [DYSpacing Fixed:8.];
  [self.root addChild:providersSection];

  [providersSection addChild:[self _providersHeaderNode]];

  _providersRowsContainer = [DYContainer newWithView:[DYView new]];
  _providersRowsContainer.direction = DYContainerDirectionVertical;
  _providersRowsContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  _providersRowsContainer.alignment = DYAlignmentTopLeft;
  _providersRowsContainer.verticalSpacing = [DYSpacing Fixed:8.];
  _providersRowsScrollContainer = [DYScrollContainer newWithContent:_providersRowsContainer];
  _providersRowsScrollContainer.size =
    [DYSize W:DYDimension.Grow H:[DYDimension.Auto withMaxValue:kDEAIGenerationSettingsProvidersMaxHeight]];
  _providersRowsScrollContainer.scrollView.hasVerticalScroller = YES;
  _providersRowsScrollContainer.scrollView.hasHorizontalScroller = NO;
  _providersRowsScrollContainer.scrollView.autohidesScrollers = YES;
  _providersRowsScrollContainer.scrollView.drawsBackground = NO;
  [providersSection addChild:_providersRowsScrollContainer];

  [self _reloadProviderRows];
}

- (DYNode *)_providersHeaderNode
{
  DYContainer *const header = [DYContainer newWithView:[DYView new]];
  header.direction = DYContainerDirectionHorizontal;
  header.alignment = DYAlignmentCenter;
  header.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  header.horizontalSpacing = [DYSpacing Fixed:8.];

  DYLabel *const titleLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Providers", @"AI settings providers section title")
                                   attributes:@{
                                     NSFontAttributeName : [NSFont
                                       boldSystemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeRegular]],
                                   }]];
  DYNode *const titleNode = [DYNode newWithView:titleLabel];
  titleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [header addChild:titleNode];

  DYNode *const spacerNode = [DYNode newWithView:[DYView new]];
  spacerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1.]];
  [header addChild:spacerNode];

  DYNode *const addButtonNode = [self _addProviderButtonNodeWithControlSize:NSControlSizeSmall];
  [header addChild:addButtonNode];

  return header;
}

- (DYNode *)_noteNodeWithString:(NSString *)string
{
  DYLabel *const label =
    [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                initWithString:string
                                                    attributes:@{
                                                      NSFontAttributeName : [NSFont fbeSmallSystemControlFont],
                                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                    }]];
  DYNode *const node = [DYNode newWithView:label];
  node.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  return node;
}

- (NSString *)_privacyNoticeText
{
  return NSLocalizedString(
    @"Your API keys are private. Origami Studio connects directly to the external or local provider you choose and stores API keys in the macOS Keychain.",
    @"AI settings privacy notice for external builds");
}

- (void)_reloadProviderRows
{
  if (_isReloadingProviderRows) {
    _needsProviderRowsReload = YES;
    return;
  }

  _isReloadingProviderRows = YES;
  do {
    _needsProviderRowsReload = NO;

    for (DYNode *node in [_providersRowsContainer.children copy]) {
      [_providersRowsContainer removeChild:node];
    }

    if (_entries.count == 0) {
      [_providersRowsContainer addChild:[self _emptyStateNode]];
      [self _invalidateLayout];
      continue;
    }

    for (DEAIGenerationPaletteEntry *entry in _entries) {
      [_providersRowsContainer addChild:[self _providerRowNodeForEntry:entry]];
    }
    [self _invalidateLayout];
  } while (_needsProviderRowsReload);
  _isReloadingProviderRows = NO;
}

- (DYNode *)_providerRowNodeForEntry:(DEAIGenerationPaletteEntry *)entry
{
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:entry.providerID];
  DYContainer *const row = [DYContainer newWithView:[DYView new]];
  row.direction = DYContainerDirectionHorizontal;
  row.alignment = DYAlignmentCenter;
  row.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  row.margins = [DYEdgeInsets Top:4];
  row.horizontalSpacing = [DYSpacing Fixed:8.];

  DYPopupButton *const providerPopup = [[DYPopupButton alloc] init];
  providerPopup.target = self;
  providerPopup.action = @selector(_providerSelectionChanged:);
  [self _associateEntryID:entry.entryID withControl:providerPopup];

  NSInteger selectedIndex = 0;
  [providerPopup addItemWithTitle:NSLocalizedString(@"Select", @"AI settings unselected provider popup title")];
  providerPopup.lastItem.enabled = NO;
  providerPopup.lastItem.representedObject = nil;
  NSArray<DEAIGenerationProviderDescriptor *> *providerDescriptors = [self _settingsProviderDescriptors];
  for (NSUInteger index = 0; index < providerDescriptors.count; index++) {
    DEAIGenerationProviderDescriptor *candidate = providerDescriptors[index];
    [providerPopup addItemWithTitle:candidate.displayName];
    providerPopup.lastItem.representedObject = candidate;
    providerPopup.lastItem.enabled = [self _providerDescriptor:candidate isSelectableForEntryID:entry.entryID];
    if ([candidate.providerID isEqualToString:entry.providerID]) {
      selectedIndex = (NSInteger)index + 1;
    }
  }
  [providerPopup selectItemAtIndex:selectedIndex];

  DYNode *const providerNode = [DYNode newWithView:providerPopup];
  providerNode.size = [DYSize W:[DYDimension Fixed:kDEAIGenerationSettingsProviderPopupWidth]
                              H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
  [row addChild:providerNode];

  DYNode *const connectionNode = [self _connectionFieldNodeForEntry:entry descriptor:descriptor];
  [row addChild:connectionNode];

  DYNode *const clearFieldNode = [self _clearFieldButtonNodeForEntry:entry descriptor:descriptor];
  if (clearFieldNode != nil) {
    [row addChild:clearFieldNode];
  }

  DYNode *const modelsNode = [self _modelsControlNodeForEntry:entry descriptor:descriptor];
  [row addChild:modelsNode];

  DYPushButton *const removeButton = [DYPushButton buttonWithTitle:@"-" target:self action:@selector(_removeProvider:)];
  removeButton.controlSize = NSControlSizeSmall;
  [self _associateEntryID:entry.entryID withControl:removeButton];
  DYNode *const removeNode = DYPushButtonAdjustNode([DYNode newWithView:removeButton]);
  removeNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [row addChild:removeNode];

  return row;
}

- (DYNode *)_emptyStateNode
{
  DYContainer *const container = [DYContainer newWithView:[DYView new]];
  container.direction = DYContainerDirectionVertical;
  container.alignment = DYAlignmentLeft;
  container.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  container.verticalSpacing = [DYSpacing Fixed:10.];
  container.paddings = [DYEdgeInsets T:6 R:0 B:6 L:0];

  [container
    addChild:[self _noteNodeWithString:NSLocalizedString(
                                         @"No providers yet. Add a provider to start building your AI palette.",
                                         @"AI settings empty state")]];
  [container addChild:[self _addProviderButtonNodeWithControlSize:NSControlSizeRegular]];

  return container;
}

- (DYNode *)_modelsControlNodeForEntry:(DEAIGenerationPaletteEntry *)entry
                            descriptor:(nullable DEAIGenerationProviderDescriptor *)descriptor
{
  if (descriptor != nil && descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
    DYTextField *const modelField = [DYTextField new];
    modelField.delegate = self;
    modelField.placeholderString = NSLocalizedString(@"Model", @"AI settings local provider model placeholder");
    NSString *modelString = entry.manualModel;
    if (modelString.length > 0) {
      modelField.stringValue = modelString;
    }
    [self _associateEntryID:entry.entryID fieldRole:DEAIGenerationSettingsFieldRoleModel withControl:modelField];

    DYNode *const modelNode = [DYNode newWithView:modelField];
    modelNode.size = [DYSize W:[DYDimension Fixed:kDEAIGenerationSettingsModelsPopupWidth]
                             H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
    return modelNode;
  }

  if (descriptor == nil || ![self _entrySupportsModelLoading:entry descriptor:descriptor]) {
    return [self _disabledModelsNodeWithTitle:[self _modelsSummaryForEntry:entry descriptor:descriptor]
                                       active:(entry.activeEnabledModels.count > 0)];
  }

  DYPopupButton *const modelsPopup = [DYPopupButton new];
  [modelsPopup setPullsDown:YES];
  modelsPopup.autoenablesItems = NO;
  [self _associateEntryID:entry.entryID withControl:modelsPopup];
  [modelsPopup removeAllItems];
  [modelsPopup addItemWithTitle:[self _modelsSummaryForEntry:entry descriptor:descriptor]];
  [self _applySummaryTitleForMenuItem:modelsPopup.itemArray.firstObject
                                title:[self _modelsSummaryForEntry:entry descriptor:descriptor]
                               active:(entry.activeEnabledModels.count > 0)];

  NSMenu *const menu = modelsPopup.menu;
  if (descriptor.supportsModelDiscovery) {
    NSString *const loadModelsTitle = entry.activeDiscoveredModels.count > 0
      ? NSLocalizedString(@"Refresh Models…", @"AI settings refresh models menu item")
      : NSLocalizedString(@"Load Models…", @"AI settings load models menu item");
    NSMenuItem *const loadItem = [[NSMenuItem alloc] initWithTitle:loadModelsTitle
                                                            action:@selector(_loadModelsMenuItemSelected:)
                                                     keyEquivalent:@""];
    loadItem.target = self;
    loadItem.representedObject = entry.entryID;
    [menu addItem:loadItem];
    [menu addItem:[NSMenuItem separatorItem]];
  }

  if (entry.activeDiscoveredModels.count > 0) {
    for (NSString *model in entry.activeDiscoveredModels) {
      NSMenuItem *const modelItem = [[NSMenuItem alloc] initWithTitle:model
                                                               action:@selector(_toggleModelMenuItemSelected:)
                                                        keyEquivalent:@""];
      modelItem.target = self;
      modelItem.state =
        [entry.activeEnabledModels containsObject:model] ? NSControlStateValueOn : NSControlStateValueOff;
      modelItem.representedObject = @{
        @"entryID" : entry.entryID,
        @"model" : model,
      };
      [menu addItem:modelItem];
    }
  } else {
    NSMenuItem *const emptyItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"No models loaded", @"AI settings models empty menu item")
                                 action:nil
                          keyEquivalent:@""];
    emptyItem.enabled = NO;
    [self _applySummaryTitleForMenuItem:emptyItem title:emptyItem.title active:NO];
    [menu addItem:emptyItem];
  }

  DYNode *const modelsNode = [DYNode newWithView:modelsPopup];
  modelsNode.size = [DYSize W:[DYDimension Fixed:kDEAIGenerationSettingsModelsPopupWidth]
                            H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
  return modelsNode;
}

- (DYNode *)_disabledModelsNodeWithTitle:(NSString *)title active:(BOOL)active
{
  DYPopupButton *const modelsPopup = [DYPopupButton new];
  [modelsPopup setPullsDown:YES];
  modelsPopup.enabled = NO;
  [modelsPopup removeAllItems];
  [modelsPopup addItemWithTitle:title];
  modelsPopup.lastItem.enabled = NO;
  [self _applySummaryTitleForMenuItem:modelsPopup.lastItem title:title active:active];

  DYNode *const modelsNode = [DYNode newWithView:modelsPopup];
  modelsNode.size = [DYSize W:[DYDimension Fixed:kDEAIGenerationSettingsModelsPopupWidth]
                            H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
  return modelsNode;
}

- (DYNode *)_addProviderButtonNodeWithControlSize:(NSControlSize)controlSize
{
  DYPushButton *const addButton =
    [DYPushButton buttonWithTitle:NSLocalizedString(@"Add Provider", @"AI settings add provider button")
                           target:self
                           action:@selector(_addProvider:)];
  addButton.controlSize = controlSize;
  DYNode *const addButtonNode = DYPushButtonAdjustNode([DYNode newWithView:addButton]);
  addButtonNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  return addButtonNode;
}

- (DYNode *)_connectionFieldNodeForEntry:(DEAIGenerationPaletteEntry *)entry
                              descriptor:(nullable DEAIGenerationProviderDescriptor *)descriptor
{
  if (descriptor == nil || descriptor.authenticationRequirement == DEAIGenerationAuthenticationRequirementAPIKey) {
    DYSecureTextField *const credentialField = [DYSecureTextField new];
    credentialField.delegate = self;
    [self _configureCredentialField:credentialField forEntry:entry];
    [self _associateEntryID:entry.entryID
                  fieldRole:DEAIGenerationSettingsFieldRoleCredential
                withControl:credentialField];

    DYNode *const node = [DYNode newWithView:credentialField];
    node.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
    return node;
  }

  DYTextField *const connectionField = [DYTextField new];
  connectionField.delegate = self;

  if (descriptor.supportsCustomEndpoint) {
    connectionField.placeholderString = NSLocalizedString(@"URL", @"AI settings local provider URL placeholder");
    NSString *const baseURL = entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL];
    if (baseURL.length > 0) {
      connectionField.stringValue = baseURL;
    }
    [self _associateEntryID:entry.entryID
                  fieldRole:DEAIGenerationSettingsFieldRoleEndpoint
                withControl:connectionField];
  } else {
    connectionField.enabled = NO;
    connectionField.placeholderString =
      NSLocalizedString(@"Managed by app authentication", @"AI settings managed authentication placeholder");
  }

  DYNode *const node = [DYNode newWithView:connectionField];
  node.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEAIGenerationSettingsFieldHeight]];
  return node;
}

- (nullable DYNode *)_clearFieldButtonNodeForEntry:(DEAIGenerationPaletteEntry *)entry
                                        descriptor:(nullable DEAIGenerationProviderDescriptor *)descriptor
{
  DEAIGenerationSettingsFieldRole fieldRole = DEAIGenerationSettingsFieldRoleEndpoint;
  BOOL shouldShowButton = NO;

  if (entry.credentialIdentifier.length > 0 &&
      (descriptor == nil || descriptor.authenticationRequirement == DEAIGenerationAuthenticationRequirementAPIKey)) {
    fieldRole = DEAIGenerationSettingsFieldRoleCredential;
    shouldShowButton = YES;
  } else if (descriptor.supportsCustomEndpoint &&
             entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL].length > 0) {
    fieldRole = DEAIGenerationSettingsFieldRoleEndpoint;
    shouldShowButton = YES;
  }

  if (!shouldShowButton) {
    return nil;
  }

  DYPushButton *const clearButton = [DYPushButton buttonWithTitle:@"\u00D7"
                                                           target:self
                                                           action:@selector(_clearConnectionOrCredential:)];
  clearButton.controlSize = NSControlSizeSmall;
  [self _associateEntryID:entry.entryID fieldRole:fieldRole withControl:clearButton];

  DYNode *const clearButtonNode = DYPushButtonAdjustNode([DYNode newWithView:clearButton]);
  clearButtonNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  return clearButtonNode;
}

- (void)_associateEntryID:(NSString *)entryID withControl:(NSControl *)control
{
  objc_setAssociatedObject(control, kDEAIGenerationEntryIDAssociationKey, entryID, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)_associateEntryID:(NSString *)entryID
                fieldRole:(DEAIGenerationSettingsFieldRole)fieldRole
              withControl:(NSControl *)control
{
  [self _associateEntryID:entryID withControl:control];
  objc_setAssociatedObject(
    control, kDEAIGenerationFieldRoleAssociationKey, @(fieldRole), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_addProvider:(id)sender
{
  DEAIGenerationPaletteEntry *const entry =
    [[DEAIGenerationPaletteEntry alloc] initWithEntryID:[[NSUUID UUID] UUIDString]
                                             providerID:DEAIGenerationProviderIdentifierUnselected
                                            displayName:@""
                                   credentialIdentifier:nil
                                      connectionOptions:@{}
                                  hostedModelProviderID:nil
                                       discoveredModels:@[]
                                          enabledModels:@[]
                                           defaultModel:nil
                                            manualModel:nil
                                                enabled:YES];
  [_entries addObject:entry];
  [self _persistEntries];
  [self _reloadProviderRows];
  [self _invalidateLayout];
  [self _scrollProvidersToBottom];
}

- (void)_clearConnectionOrCredential:(NSControl *)sender
{
  NSString *const entryID = objc_getAssociatedObject(sender, kDEAIGenerationEntryIDAssociationKey);
  NSNumber *const roleValue = objc_getAssociatedObject(sender, kDEAIGenerationFieldRoleAssociationKey);
  if (entryID.length == 0 || roleValue == nil) {
    return;
  }

  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  switch ((DEAIGenerationSettingsFieldRole)roleValue.unsignedIntegerValue) {
    case DEAIGenerationSettingsFieldRoleCredential: {
      if (existingEntry.credentialIdentifier.length > 0) {
        NSError *error = nil;
        if (![_credentialStore removeCredentialForIdentifier:existingEntry.credentialIdentifier error:&error]) {
          [self _presentError:error];
          return;
        }
      }

      _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                                 providerID:existingEntry.providerID
                                                                displayName:existingEntry.displayName
                                                       credentialIdentifier:nil
                                                          connectionOptions:existingEntry.connectionOptions
                                                      hostedModelProviderID:existingEntry.hostedModelProviderID
                                                           discoveredModels:existingEntry.discoveredModels
                                                              enabledModels:existingEntry.enabledModels
                                                               defaultModel:existingEntry.defaultModel
                                                                manualModel:existingEntry.manualModel
                                                                    enabled:existingEntry.isEnabled];
      break;
    }
    case DEAIGenerationSettingsFieldRoleEndpoint: {
      NSMutableDictionary<NSString *, NSString *> *connectionOptions = [existingEntry.connectionOptions mutableCopy];
      [connectionOptions removeObjectForKey:DEAIGenerationConnectionOptionBaseURL];

      _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                                 providerID:existingEntry.providerID
                                                                displayName:existingEntry.displayName
                                                       credentialIdentifier:existingEntry.credentialIdentifier
                                                          connectionOptions:connectionOptions
                                                      hostedModelProviderID:existingEntry.hostedModelProviderID
                                                           discoveredModels:existingEntry.discoveredModels
                                                              enabledModels:existingEntry.enabledModels
                                                               defaultModel:existingEntry.defaultModel
                                                                manualModel:existingEntry.manualModel
                                                                    enabled:existingEntry.isEnabled];
      break;
    }
    case DEAIGenerationSettingsFieldRoleModel: {
      DEAIGenerationProviderDescriptor *const descriptor =
        [DEAIGenerationProviderDescriptor descriptorWithIdentifier:existingEntry.providerID];
      NSArray<NSString *> *enabledModels = existingEntry.enabledModels;
      NSString *defaultModel = existingEntry.defaultModel;
      NSString *manualModel = existingEntry.manualModel;
      if (descriptor.modelSelectionBehavior == DEAIGenerationModelSelectionBehaviorManualEntry) {
        manualModel = nil;
      } else if ([existingEntry.hostedModelProviderID isEqualToString:existingEntry.providerID]) {
        enabledModels = @[];
        defaultModel = nil;
      }

      _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                                 providerID:existingEntry.providerID
                                                                displayName:existingEntry.displayName
                                                       credentialIdentifier:existingEntry.credentialIdentifier
                                                          connectionOptions:existingEntry.connectionOptions
                                                      hostedModelProviderID:existingEntry.hostedModelProviderID
                                                           discoveredModels:existingEntry.discoveredModels
                                                              enabledModels:enabledModels
                                                               defaultModel:defaultModel
                                                                manualModel:manualModel
                                                                    enabled:existingEntry.isEnabled];
      break;
    }
    default:
      return;
  }

  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)_removeProvider:(NSControl *)sender
{
  NSString *const entryID = objc_getAssociatedObject(sender, kDEAIGenerationEntryIDAssociationKey);
  if (entryID.length == 0) {
    return;
  }

  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const entry = _entries[index];
  if (entry.credentialIdentifier.length > 0) {
    NSError *error = nil;
    if (![_credentialStore removeCredentialForIdentifier:entry.credentialIdentifier error:&error]) {
      [self _presentError:error];
      return;
    }
  }

  [_entries removeObjectAtIndex:index];
  [self _persistEntries];
  [self _reloadProviderRows];
  [self _invalidateLayout];
}

- (void)_providerSelectionChanged:(DYPopupButton *)sender
{
  NSString *const entryID = objc_getAssociatedObject(sender, kDEAIGenerationEntryIDAssociationKey);
  DEAIGenerationProviderDescriptor *const descriptor = sender.selectedItem.representedObject;
  if (entryID.length == 0 || descriptor == nil) {
    return;
  }

  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  if ([existingEntry.providerID isEqualToString:descriptor.providerID]) {
    return;
  }

  NSMutableDictionary<NSString *, NSString *> *connectionOptions = [existingEntry.connectionOptions mutableCopy];
  NSDictionary<NSString *, NSString *> *defaultConnectionOptions =
    [self _defaultConnectionOptionsForProviderDescriptor:descriptor excludingEntryID:entryID];
  for (NSString *key in defaultConnectionOptions) {
    if (connectionOptions[key].length == 0) {
      connectionOptions[key] = defaultConnectionOptions[key];
    }
  }

  _entries[index] = [[DEAIGenerationPaletteEntry alloc]
          initWithEntryID:existingEntry.entryID
               providerID:descriptor.providerID
              displayName:[self _displayNameForProviderDescriptor:descriptor excludingEntryID:entryID]
     credentialIdentifier:existingEntry.credentialIdentifier
        connectionOptions:connectionOptions
    hostedModelProviderID:existingEntry.hostedModelProviderID
         discoveredModels:existingEntry.discoveredModels
            enabledModels:existingEntry.enabledModels
             defaultModel:existingEntry.defaultModel
              manualModel:existingEntry.manualModel
                  enabled:existingEntry.isEnabled];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSControl *const control = DESafeCastToClass(notification.object, NSControl);
  if (control == nil) {
    return;
  }

  NSString *const entryID =
    DESafeCastToClass(objc_getAssociatedObject(control, kDEAIGenerationEntryIDAssociationKey), NSString);
  NSNumber *const roleValue = DESafeNumber(objc_getAssociatedObject(control, kDEAIGenerationFieldRoleAssociationKey));
  if (entryID.length == 0 || roleValue == nil) {
    return;
  }

  switch ((DEAIGenerationSettingsFieldRole)roleValue.unsignedIntegerValue) {
    case DEAIGenerationSettingsFieldRoleCredential:
      if (DYSecureTextField *const credentialField = DESafeCastToClass(control, DYSecureTextField)) {
        [self _saveCredentialField:credentialField forEntryID:entryID];
      }
      break;
    case DEAIGenerationSettingsFieldRoleEndpoint:
      if (DYTextField *const endpointField = DESafeCastToClass(control, DYTextField)) {
        [self _saveEndpointField:endpointField forEntryID:entryID];
      }
      break;
    case DEAIGenerationSettingsFieldRoleModel:
      if (DYTextField *const modelField = DESafeCastToClass(control, DYTextField)) {
        [self _saveModelField:modelField forEntryID:entryID];
      }
      break;
    default:
      break;
  }
}

- (void)_loadModelsMenuItemSelected:(NSMenuItem *)sender
{
  NSString *const entryID = DESafeCastToClass(sender.representedObject, NSString);
  if (entryID.length == 0) {
    return;
  }

  [self _loadModelsForEntryID:entryID];
}

- (void)_toggleModelMenuItemSelected:(NSMenuItem *)sender
{
  NSDictionary *const payload = DESafeDictionary(sender.representedObject);
  NSString *const entryID = DESafeCastToClass(payload[@"entryID"], NSString);
  NSString *const model = DESafeCastToClass(payload[@"model"], NSString);
  if (entryID.length == 0 || model.length == 0) {
    return;
  }

  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  NSMutableOrderedSet<NSString *> *enabledModels =
    [NSMutableOrderedSet orderedSetWithArray:existingEntry.activeEnabledModels];
  if ([enabledModels containsObject:model]) {
    [enabledModels removeObject:model];
  } else {
    [enabledModels addObject:model];
  }

  NSString *defaultModel = existingEntry.activeDefaultModel;
  if (enabledModels.count == 0) {
    defaultModel = nil;
  } else if (defaultModel.length == 0 || ![enabledModels containsObject:defaultModel]) {
    defaultModel = enabledModels.array.firstObject;
  }

  _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                             providerID:existingEntry.providerID
                                                            displayName:existingEntry.displayName
                                                   credentialIdentifier:existingEntry.credentialIdentifier
                                                      connectionOptions:existingEntry.connectionOptions
                                                  hostedModelProviderID:existingEntry.providerID
                                                       discoveredModels:existingEntry.activeDiscoveredModels
                                                          enabledModels:enabledModels.array
                                                           defaultModel:defaultModel
                                                            manualModel:existingEntry.manualModel
                                                                enabled:existingEntry.isEnabled];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)_loadModelsForEntryID:(NSString *)entryID
{
  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const entry = _entries[index];
  auto __weak weakSelf = self;
  [_modelDiscoveryService discoverModelsForEntry:entry
                                      completion:^(NSArray<NSString *> *_Nullable models, NSError *_Nullable error) {
                                        [weakSelf _handleDiscoveredModels:models error:error forEntryID:entryID];
                                      }];
}

- (void)_handleDiscoveredModels:(nullable NSArray<NSString *> *)models
                          error:(nullable NSError *)error
                     forEntryID:(NSString *)entryID
{
  if (error) {
    [self _presentError:error];
    return;
  }

  if (models.count == 0) {
    NSString *const description =
      NSLocalizedString(@"No models were returned for this provider.", @"AI settings no models returned error");
    [self _presentError:[NSError errorWithDomain:@"DEAIGenerationSettingsView"
                                            code:-1
                                        userInfo:@{
                                          NSLocalizedDescriptionKey : description,
                                        }]];
    return;
  }

  [self _saveDiscoveredModels:models forEntryID:entryID];
}

- (void)_saveCredentialField:(DYSecureTextField *)field forEntryID:(NSString *)entryID
{
  NSString *const credential =
    [field.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  if (credential.length == 0) {
    return;
  }

  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  NSString *credentialIdentifier = existingEntry.credentialIdentifier;
  if (credentialIdentifier.length == 0) {
    credentialIdentifier = [[NSUUID UUID] UUIDString];
  }

  NSError *error = nil;
  if (![_credentialStore saveCredential:credential forIdentifier:credentialIdentifier error:&error]) {
    [self _presentError:error];
    return;
  }

  _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                             providerID:existingEntry.providerID
                                                            displayName:existingEntry.displayName
                                                   credentialIdentifier:credentialIdentifier
                                                      connectionOptions:existingEntry.connectionOptions
                                                  hostedModelProviderID:existingEntry.hostedModelProviderID
                                                       discoveredModels:existingEntry.discoveredModels
                                                          enabledModels:existingEntry.enabledModels
                                                           defaultModel:existingEntry.defaultModel
                                                            manualModel:existingEntry.manualModel
                                                                enabled:existingEntry.isEnabled];
  field.stringValue = @"";
  [self _configureCredentialField:field forEntry:_entries[index]];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)_saveEndpointField:(DYTextField *)field forEntryID:(NSString *)entryID
{
  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  NSString *const rawBaseURL =
    [field.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  NSMutableDictionary<NSString *, NSString *> *connectionOptions = [existingEntry.connectionOptions mutableCopy];
  if (rawBaseURL.length > 0) {
    connectionOptions[DEAIGenerationConnectionOptionBaseURL] = rawBaseURL;
  } else {
    [connectionOptions removeObjectForKey:DEAIGenerationConnectionOptionBaseURL];
  }

  _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                             providerID:existingEntry.providerID
                                                            displayName:existingEntry.displayName
                                                   credentialIdentifier:existingEntry.credentialIdentifier
                                                      connectionOptions:connectionOptions
                                                  hostedModelProviderID:existingEntry.hostedModelProviderID
                                                       discoveredModels:existingEntry.discoveredModels
                                                          enabledModels:existingEntry.enabledModels
                                                           defaultModel:existingEntry.defaultModel
                                                            manualModel:existingEntry.manualModel
                                                                enabled:existingEntry.isEnabled];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)_saveModelField:(DYTextField *)field forEntryID:(NSString *)entryID
{
  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  NSString *const model =
    [field.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

  _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                             providerID:existingEntry.providerID
                                                            displayName:existingEntry.displayName
                                                   credentialIdentifier:existingEntry.credentialIdentifier
                                                      connectionOptions:existingEntry.connectionOptions
                                                  hostedModelProviderID:existingEntry.hostedModelProviderID
                                                       discoveredModels:existingEntry.discoveredModels
                                                          enabledModels:existingEntry.enabledModels
                                                           defaultModel:existingEntry.defaultModel
                                                            manualModel:model.length > 0 ? model : nil
                                                                enabled:existingEntry.isEnabled];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (NSString *)_modelsSummaryForEntry:(DEAIGenerationPaletteEntry *)entry
                          descriptor:(nullable DEAIGenerationProviderDescriptor *)descriptor
{
  NSUInteger const modelCount = entry.activeEnabledModels.count;
  if (modelCount == 0) {
    return (descriptor == nil || (descriptor.supportsModelDiscovery && entry.activeDiscoveredModels.count == 0))
      ? NSLocalizedString(@"No models loaded", @"AI settings models summary with no models")
      : NSLocalizedString(@"No models selected", @"AI settings models summary with no models");
  }
  if (modelCount == 1) {
    NSString *const firstModel = entry.activeEnabledModels.firstObject;
    if (firstModel.length > 0) {
      return firstModel;
    }
    return NSLocalizedString(@"1 model", @"AI settings one model summary fallback");
  }
  return [NSString
    stringWithFormat:NSLocalizedString(@"%lu models", @"AI settings models summary count"), (unsigned long)modelCount];
}

- (NSString *)_credentialPlaceholderForEntry:(DEAIGenerationPaletteEntry *)entry
{
  if (entry.credentialIdentifier.length == 0) {
    return NSLocalizedString(@"Add API key", @"AI settings API key placeholder");
  }

  return NSLocalizedString(@"API key saved", @"AI settings saved API key placeholder");
}

- (NSArray<DEAIGenerationProviderDescriptor *> *)_settingsProviderDescriptors
{
  return [DEAIGenerationProviderDescriptor builtInProviderDescriptors];
}

- (NSArray<DEAIGenerationPaletteEntry *> *)_settingsEntriesFromPaletteEntries:
  (NSArray<DEAIGenerationPaletteEntry *> *)paletteEntries
{
  return [paletteEntries copy];
}

- (void)_reloadEntriesFromSettings
{
  _entries = [[self _settingsEntriesFromPaletteEntries:_settings.paletteEntries] mutableCopy];
}

- (BOOL)_providerDescriptor:(DEAIGenerationProviderDescriptor *)descriptor
     isSelectableForEntryID:(nullable NSString *)entryID
{
  if (descriptor.supportsMultiplePaletteEntries) {
    return YES;
  }

  for (DEAIGenerationPaletteEntry *entry in _entries) {
    if (entryID.length > 0 && [entry.entryID isEqualToString:entryID]) {
      continue;
    }
    if ([entry.providerID isEqualToString:descriptor.providerID]) {
      return NO;
    }
  }
  return YES;
}

- (BOOL)_entrySupportsModelLoading:(DEAIGenerationPaletteEntry *)entry
                        descriptor:(DEAIGenerationProviderDescriptor *)descriptor
{
  switch (descriptor.authenticationRequirement) {
    case DEAIGenerationAuthenticationRequirementAPIKey:
      return entry.credentialIdentifier.length > 0;
    case DEAIGenerationAuthenticationRequirementNone:
      return YES;
    default:
      return NO;
  }
}

- (NSString *)_displayNameForProviderDescriptor:(DEAIGenerationProviderDescriptor *)descriptor
                               excludingEntryID:(nullable NSString *)entryID
{
  NSUInteger duplicateCount = 0;
  for (DEAIGenerationPaletteEntry *entry in _entries) {
    if (entryID.length > 0 && [entry.entryID isEqualToString:entryID]) {
      continue;
    }
    if ([entry.providerID isEqualToString:descriptor.providerID]) {
      duplicateCount++;
    }
  }

  if (!descriptor.supportsMultiplePaletteEntries || duplicateCount == 0) {
    return descriptor.displayName;
  }
  return [NSString stringWithFormat:@"%@ %lu", descriptor.displayName, (unsigned long)(duplicateCount + 1)];
}

- (NSDictionary<NSString *, NSString *> *)_defaultConnectionOptionsForProviderDescriptor:
                                            (DEAIGenerationProviderDescriptor *)descriptor
                                                                        excludingEntryID:(nullable NSString *)entryID
{
  NSMutableDictionary<NSString *, NSString *> *connectionOptions = [descriptor.defaultConnectionOptions mutableCopy];
  if (![descriptor.providerID isEqualToString:DEAIGenerationProviderIdentifierOpenAICompatibleLocal]) {
    return [connectionOptions copy];
  }

  for (DEAIGenerationPaletteEntry *entry in [_entries reverseObjectEnumerator]) {
    if (entryID.length > 0 && [entry.entryID isEqualToString:entryID]) {
      continue;
    }

    NSString *const existingBaseURL = entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL];
    if (existingBaseURL.length > 0) {
      connectionOptions[DEAIGenerationConnectionOptionBaseURL] = existingBaseURL;
      break;
    }
  }

  return [connectionOptions copy];
}

- (NSUInteger)_indexOfEntryWithID:(NSString *)entryID
{
  return [_entries indexOfObjectPassingTest:^BOOL(DEAIGenerationPaletteEntry *entry, NSUInteger idx, BOOL *stop) {
    return [entry.entryID isEqualToString:entryID];
  }];
}

- (void)_saveDiscoveredModels:(NSArray<NSString *> *)discoveredModels forEntryID:(NSString *)entryID
{
  NSUInteger const index = [self _indexOfEntryWithID:entryID];
  if (index == NSNotFound) {
    return;
  }

  DEAIGenerationPaletteEntry *const existingEntry = _entries[index];
  NSMutableArray<NSString *> *enabledModels = [NSMutableArray new];
  for (NSString *model in existingEntry.activeEnabledModels) {
    if ([discoveredModels containsObject:model]) {
      [enabledModels addObject:model];
    }
  }

  NSString *defaultModel = existingEntry.activeDefaultModel;
  if (enabledModels.count == 0) {
    defaultModel = nil;
  } else if (defaultModel.length == 0 || ![enabledModels containsObject:defaultModel]) {
    defaultModel = enabledModels.firstObject;
  }

  _entries[index] = [[DEAIGenerationPaletteEntry alloc] initWithEntryID:existingEntry.entryID
                                                             providerID:existingEntry.providerID
                                                            displayName:existingEntry.displayName
                                                   credentialIdentifier:existingEntry.credentialIdentifier
                                                      connectionOptions:existingEntry.connectionOptions
                                                  hostedModelProviderID:existingEntry.providerID
                                                       discoveredModels:discoveredModels
                                                          enabledModels:enabledModels
                                                           defaultModel:defaultModel
                                                            manualModel:existingEntry.manualModel
                                                                enabled:existingEntry.isEnabled];
  [self _persistEntries];
  [self _reloadProviderRows];
}

- (void)_persistEntries
{
  _settings.paletteEntries = [_entries copy];
  [self _reloadEntriesFromSettings];
}

- (void)_scrollProvidersToBottom
{
  NSScrollView *const scrollView = _providersRowsScrollContainer.scrollView;
  NSClipView *const clipView = scrollView.contentView;
  NSView *const documentView = scrollView.documentView;
  if (clipView == nil || documentView == nil) {
    return;
  }

  [self.root layoutIfNeeded];
  [documentView layoutSubtreeIfNeeded];

  CGFloat const maxScrollY = std::max(0., NSHeight(documentView.bounds) - NSHeight(clipView.bounds));
  [clipView scrollToPoint:NSMakePoint(0., maxScrollY)];
  [scrollView reflectScrolledClipView:clipView];
}

- (void)_configureCredentialField:(DYSecureTextField *)field forEntry:(DEAIGenerationPaletteEntry *)entry
{
  NSString *const placeholder = [self _credentialPlaceholderForEntry:entry];
  BOOL const hasSavedCredential = entry.credentialIdentifier.length > 0;
  [self _applyPlaceholderText:placeholder active:hasSavedCredential toTextField:field];
}

- (void)_applyPlaceholderText:(NSString *)placeholder active:(BOOL)active toTextField:(NSTextField *)textField
{
  textField.textColor = [NSColor controlTextColor];
  textField.placeholderAttributedString =
    [[NSAttributedString alloc] initWithString:placeholder
                                    attributes:@{
                                      NSForegroundColorAttributeName : [self _summaryTextColorActive:active],
                                    }];
}

- (void)_applySummaryTitleForMenuItem:(nullable NSMenuItem *)menuItem title:(NSString *)title active:(BOOL)active
{
  if (menuItem == nil) {
    return;
  }

  menuItem.attributedTitle =
    [[NSAttributedString alloc] initWithString:title
                                    attributes:@{
                                      NSForegroundColorAttributeName : [self _summaryTextColorActive:active],
                                    }];
}

- (NSColor *)_summaryTextColorActive:(BOOL)active
{
  return active ? [NSColor controlTextColor] : [NSColor deTextSecondary];
}

- (void)_invalidateLayout
{
  [self.root layoutIfNeeded];
  [self layoutSubtreeIfNeeded];
}

- (void)_presentError:(NSError *)error
{
  if (!error) {
    return;
  }

  NSAlert *const alert = [NSAlert alertWithError:error];
  if (self.window) {
    [alert beginSheetModalForWindow:self.window completionHandler:nil];
  } else {
    [alert runModal];
  }
}

@end

NS_ASSUME_NONNULL_END
