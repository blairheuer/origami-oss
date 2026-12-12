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

#import "DEPatchPickerController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEAnalyticsSources.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInspectorLayerIDUtils.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchUpgradeController.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorLib/NSViewController+DEAnalytics.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <PatchPickerCore/DEPatchSuggestionsLoggingProvider.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <Utils/NSImage+DEAdditions.h>
#import <ViewUtils/DEPopover.h>
#import <Viewutils/DEPanel.h>

#import "DEPatchPickerPopoverViewController.h"
#import "DEPatchPickerSectionController.h"
#import "DEPatchPickerSectionControllerProvidesUI.h"

@interface DEPatchPickerController () <DEPatchPickerPopoverViewControllerDelegate,
                                       DEPatchPickerSectionControllerPickerInterface,
                                       DEPatchPickerSectionControllerUIPickerInterface,
                                       DEPatchSuggestionsLoggingContext,
                                       NSPopoverDelegate,
                                       NSWindowDelegate>

@property (nonatomic, readonly, weak) DEPatchPickerPopoverViewController *popoverController;
@property (nonatomic, readonly, weak) DEPatchPickerPopoverViewController *panelController;

@end

@implementation DEPatchPickerController {
  BOOL _isReplacing;
  DEPopover *_popover;
  DEPanel *_panel;
  CGPoint _insertionPoint;

  DEPatchPickerType _initialConfiguredType;
  DEPatchLibrary *_patchLibrary;
  id<DEPatchSuggestionsProvider> _patchSuggestionsProvider;
  id<DEPatchSuggestionsUIProvider> _patchSuggestionsUIProvider;
  id<DEPatchSuggestionsLoggingProvider> _patchSuggestionsLoggingProvider;
  __weak DEModelController *_modelController;

  NSButton *_button;
  NSMenuItem *_layerInsertionMenuItem;
  NSMenuItem *_alternatingLayerInsertionMenuItem;

  BOOL _isSwitchingTab;
  NSString *_currentSuggestionSessionIdentifier;
  NSString *_currentPickerSessionIdentifier;

  // Additional sections API
  // TODO: Eventually, section controllers should drive ALL the data into the picker
  // but this is a larger refactor and will happen slowly
  NSArray<id<DEPatchPickerSectionController>> *_additionalSections;
  // Async sections provide async results when querying the picker
  NSArray<id<DEPatchPickerAsyncSectionController>> *_asyncSections;
  // This will be nil if we're showing the default sections
  id<DEPatchPickerSectionController> _displayedAdditionalSection;
}
@synthesize editorInterface = _editorInterface;
@synthesize platform = _platform;
@synthesize upgradeController = _upgradeController;
@synthesize graphDelegate = _graphDelegate;
@synthesize insertionPoint = _insertionPoint;
@synthesize portToConnectTo = _portToConnectTo;
@synthesize layerDelegate = _layerDelegate;
@synthesize layerInsertionMenuItem = _layerInsertionMenuItem;
@synthesize alternatingLayerInsertionMenuItem = _alternatingLayerInsertionMenuItem;
@synthesize additionalSectionDelegate = _additionalSectionDelegate;

- (instancetype)initWithPatchLibrary:(DEPatchLibrary *)patchLibrary
                     modelController:(DEModelController *)modelController
                     editorInterface:(id<DEEditorControllerInterface>)editorInterface
            patchSuggestionsProvider:(nullable id<DEPatchSuggestionsProvider>)patchSuggestionsProvider
          patchSuggestionsUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)patchSuggestionsUIProvider
     patchSuggestionsLoggingProvider:(nullable id<DEPatchSuggestionsLoggingProvider>)patchSuggestionsLoggingProvider
                  additionalSections:(NSArray<id<DEPatchPickerSectionController>> *)additionalSections
                asyncResultProviders:(nonnull NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncResultProviders
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patchLibrary = patchLibrary;
  _modelController = modelController;
  _editorInterface = editorInterface;
  _patchSuggestionsProvider = patchSuggestionsProvider;
  _patchSuggestionsUIProvider = patchSuggestionsUIProvider;
  _patchSuggestionsLoggingProvider = patchSuggestionsLoggingProvider;
  _additionalSections = additionalSections;
  _asyncSections = asyncResultProviders;
  // Verify that for now our additional sections all provide custom UI
  for (id<DEPatchPickerSectionController> customSection in additionalSections) {
    id<DEPatchPickerSectionControllerProvidesUI> uiSection =
      DESafeCastToProtocol(customSection, DEPatchPickerSectionControllerProvidesUI);
    DEReportMustFixIfNil(
      uiSection,
      @"Expected all custom sections to conform to DEPatchPickerSectionControllerProvidesUI right now. This API currently does not support any other kind of sections");
    [customSection initializeWithPickerInterface:self];
    // Configure our section with the UI interface
    [uiSection initializeWithPickerUIInterface:self];
  }
  return self;
}

- (DEPatchPickerPopoverViewController *)currentViewController
{
  if (_popover) {
    return DESafeCastToClass(_popover.contentViewController, DEPatchPickerPopoverViewController);
  } else if (_panel) {
    return DESafeCastToClass(_panel.contentViewController, DEPatchPickerPopoverViewController);
  }
  return nil;
}

- (DEPatchPickerPopoverViewController *)popoverController
{
  return _popover ? DESafeCastToClass(_popover.contentViewController, DEPatchPickerPopoverViewController) : nil;
}

- (DEPatchPickerPopoverViewController *)panelController
{
  return _panel ? DESafeCastToClass(_panel.contentViewController, DEPatchPickerPopoverViewController) : nil;
}

- (BOOL)isKeyWindow
{
  return [NSApp keyWindow] == _panel;
}

- (void)detachIfVisible
{
  if (_popover) {
    [self _detachPopover:self.popoverController.activeTab];
  }
}

- (void)insertTheCurrentPatchBeingInserted
{
  [self.popoverController insertTheCurrentPatchBeingInserted];
}

- (void)close
{
  [_popover close];
}

#pragma mark - Menu Item

- (NSMenuItem *)layerInsertionMenuItem
{
  if (!_layerInsertionMenuItem) {
    _layerInsertionMenuItem = [NSMenuItem new];
    _layerInsertionMenuItem.title = NSLocalizedString(@"Layer\u2026", nil);
    _layerInsertionMenuItem.keyEquivalent = @"\r";
    _layerInsertionMenuItem.keyEquivalentModifierMask = NSEventModifierFlagCommand;
    _layerInsertionMenuItem.image = [[NSImage imageNamed:@"glyph-patch-layers"] withTemplate:YES];
    _layerInsertionMenuItem.action = @selector(showLayerPicker:);
    _layerInsertionMenuItem.tag = DEAnalyticsSourceToolbarItem; // Mark so we can differentiate sources.
  }
  return _layerInsertionMenuItem;
}

- (NSMenuItem *)alternatingLayerInsertionMenuItem
{
  if (!_alternatingLayerInsertionMenuItem) {
    _alternatingLayerInsertionMenuItem = [NSMenuItem new];
    _alternatingLayerInsertionMenuItem.title = NSLocalizedString(@"Layer\u2026", nil);
    _alternatingLayerInsertionMenuItem.keyEquivalent = @"\r";
    _alternatingLayerInsertionMenuItem.keyEquivalentModifierMask =
      NSEventModifierFlagCommand | NSEventModifierFlagShift;
    _alternatingLayerInsertionMenuItem.image = [[NSImage imageNamed:@"glyph-patch-layers"] withTemplate:YES];
    _alternatingLayerInsertionMenuItem.alternate = YES;
    _alternatingLayerInsertionMenuItem.action = @selector(showLayerPicker:);
    _alternatingLayerInsertionMenuItem.tag =
      DEAnalyticsSourceToolbarItemAlternate; // Mark so we can differentiate sources.
  }
  return _alternatingLayerInsertionMenuItem;
}

#pragma mark - NSPopover

- (void)showLayerPicker:(id)sender
{
  NSMenuItem *senderItem = DESafeCastToClass(sender, NSMenuItem);
  DEAnalyticsSource source = DEAnalyticsSourceUndefined;
  if (senderItem) {
    source = static_cast<DEAnalyticsSource>(senderItem.tag);
  }
  DEPatchPickerAction action = DEPatchPickerActionFromDEAnalyticsSource(source);
  [self showLayerPickerWithAction:action andSource:SourceNameFromDEAnalyticsSource(source)];
}

- (void)showLayerPickerWithAction:(DEPatchPickerAction)action andSource:(NSString *)source
{
  _isReplacing = (action == DEPatchPickerActionReplace);
  _portToConnectTo = nil;
  if (!self.editorInterface.canInsertLayersInCurrentContainer) {
    return;
  }

  if ([self _layerPickerVisible]) {
    [self _reconfigurePopoverControllers];
    return;
  } else if ([self _patchPickerVisible]) {
    [self _reconfigurePopoverControllers];
    if (_panel) {
      self.panelController.activeTab = DEPatchPickerTypeLayer;
    } else if (_popover) {
      [self _detachPopover];
    }
    return;
  }

  [DEAnalytics.sharedAnalytics trackEventWithName:DEAnalyticsEvent.LayerInsertionPopoverOpened
                                         userInfo:@{@"source" : source}];
  [[DEFalcoAnalytics sharedAnalytics] logLayerInsertionPopoverOpened:source];

  _insertionPoint = CGPointZero;

  [self _initPickerPanelForType:DEPatchPickerTypeLayer];

  const auto presentingView = [self.layerDelegate patchPickerController:self viewToUseForPresentingFromView:nil];

  [_panel showCenteredInView:presentingView];
}

- (void)showPatchPickerRelativeToView:(NSView *)relativeToView
                               action:(DEPatchPickerAction)action
                     connectingToPort:(DEPortModel *)port
                              atPoint:(CGPoint)point
{
  _isReplacing = (action == DEPatchPickerActionReplace);
  _portToConnectTo = port;
  _insertionPoint = point;

  if ([self _patchPickerVisible]) {
    [self _reconfigurePopoverControllers];
    return;
  } else if ([self _layerPickerVisible]) {
    [self _reconfigurePopoverControllers];
    self.panelController.activeTab = DEPatchPickerTypePatch;
    return;
  }

  if (NSIsEmptyRect(relativeToView.visibleRect)) {
    // We have to wait for the relative view to be drawn; we assume it will be by next frame
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (auto strongSelf = weakSelf) {
        [strongSelf _showPatchPickerRelativeToView:relativeToView];
      }
    });
  } else {
    [self _showPatchPickerRelativeToView:relativeToView];
  }
}

- (void)getComponentStoreSearchResults:(NSString *)searchText
{
  self.panelController.activeTab = DEPatchPickerTypeLayer;
  [self.panelController getComponentStoreSearchResults:searchText];
}

- (void)_showPatchPickerRelativeToView:(NSView *)relativeToView
{
  DEPatchPickerPopoverViewController *popoverController =
    [self _patchPickerPopoverControllerWithPatchType:DEPatchPickerTypePatch];
  [self _configurePopoverController:popoverController];

  _popover = [DEPopover new];
  _popover.contentViewController = popoverController;
  _popover.appearance = NSApp.appearance;
  _popover.delegate = self;

  // If we didn't get a view for our popover then bail and don't crash
  if (!relativeToView) {
    DEReportMustFix(@"Trying to show popover relative to view, but none found.");
    NSBeep();
    return;
  }
  [_popover showRelativeToRect:relativeToView.bounds ofView:relativeToView preferredEdge:NSMinYEdge];

  if (!_popover.shown) {
    // We call the delegate method if the popover couldn't be shown for whatever reason
    [self _handleCancel];
  } else {
    _popover.contentViewController.view.window.level = NSFloatingWindowLevel;
    NSWindow *potentialParent = [[NSApplication sharedApplication] mainWindow];
    if (potentialParent) {
      [potentialParent addChildWindow:_popover.contentViewController.view.window ordered:NSWindowAbove];
    }
  }
}

- (void)_initPickerPanelForType:(DEPatchPickerType)type
{
  _initialConfiguredType = type;

  DEPatchPickerPopoverViewController *panelController = [self _patchPickerPopoverControllerWithPatchType:type];
  [self _configurePopoverController:panelController];

  _panel = [[DEPanel alloc] initWithContentViewController:panelController];
  _panel.delegate = self;
  _panel.hidesOnDeactivate = NO;
  _panel.movableByWindowBackground = NO;
}

- (DEPatchPickerPopoverViewController *)_patchPickerPopoverControllerWithPatchType:(DEPatchPickerType)patchType
{
  _initialConfiguredType = patchType;
  NSArray<NSString *> *selectedPatchesPrototypes = @[];
  if (patchType == DEPatchPickerTypeLayer) {
    const auto selectedPatches = [self.editorInterface.editor.currentContainer.patchGraph
      findPatchesWithIdentifiers:self.editorInterface.editor.focus.selectedPatches];
    if (selectedPatches) {
      selectedPatchesPrototypes = [selectedPatches map:^NSString *(DEPatchInstance *patch) {
        return patch.prototype;
      }];
    }
  }
  if (!_isSwitchingTab) {
    // Reset some state if this is a new configuration and not a tab switch.
    // This state should be reset regardless of patch picker type because we could be opening the picker for layers
    // but then switch to patches and we expect this state to be ready in those cases and vice versa.
    _currentSuggestionSessionIdentifier = NSUUID.UUID.UUIDString;
  }

  // Create our view controller to show the content of the popover
  DEPatchPickerPopoverViewController *controller =
    [[DEPatchPickerPopoverViewController alloc] initWithPatchType:patchType
                                                     patchLibrary:_patchLibrary
                                         patchSuggestionsProvider:_patchSuggestionsProvider
                                       patchSuggestionsUIProvider:_patchSuggestionsUIProvider
                                  patchSuggestionsLoggingProvider:_patchSuggestionsLoggingProvider
                                   patchSuggestionsLoggingContext:self.currentLoggingContext
                                                  modelController:_modelController
                                                  editorInterface:_editorInterface
                                                    layersEnabled:self.editorInterface.canInsertLayersInCurrentContainer
                                        selectedPatchesPrototypes:selectedPatchesPrototypes
                                                      isReplacing:_isReplacing
                                               additionalSections:_additionalSections
                                             asyncResultProviders:_asyncSections];

  controller.delegate = self;
  return controller;
}

- (void)_detachPopover
{
  [self _detachPopover:DEPatchPickerTypeLayer];
}

- (void)_detachPopover:(DEPatchPickerType)patchPickerType
{
  [self _initPickerPanelForType:DEPatchPickerTypeLayer];
  if (patchPickerType == DEPatchPickerTypePatch) {
    self.panelController.activeTab = DEPatchPickerTypePatch;
  }
  [_panel showReplacingPopoverWithBottomArrow:_popover];
  self.panelController.searchText = self.popoverController.searchText;
  [self _closePopover];
}

- (void)_reconfigurePopoverControllers
{
  [self _configurePopoverController:self.popoverController];
  [self _configurePopoverController:self.panelController];
}

- (void)_configurePopoverController:(DEPatchPickerPopoverViewController *)popoverController
{
  popoverController.device = _editorInterface.device;
  popoverController.showHidden = NSApp.currentEvent.shiftIsDown || DEPreferences.alwaysShowAllPatches;
  popoverController.port = _portToConnectTo;
  popoverController.isReplacing = _isReplacing;
}

- (BOOL)_layerPickerVisible
{
  if (_popover) {
    return self.popoverController.activeTab == DEPatchPickerTypeLayer;
  }
  if (_panel) {
    return self.panelController.activeTab == DEPatchPickerTypeLayer;
  }
  return NO;
}

- (BOOL)_patchPickerVisible
{
  if (_popover) {
    return self.popoverController.activeTab == DEPatchPickerTypePatch;
  }
  if (_panel) {
    return self.panelController.activeTab == DEPatchPickerTypePatch;
  }
  return NO;
}

#pragma mark - DEPatchPickerPopoverViewControllerDelegate

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                  didPickLibraryMain:(DEPatchLibraryMain *)main
      suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect
            analyticsExtraDataFields:(NSDictionary<NSString *, id> *)analyticsExtraDataFields
                              ofType:(DEPatchPickerType)patchPickerType
                              action:(DEPatchPickerAction)action
{
  NSString *prototype = main.libraryInfo.prototype;
  [DEPatchLibrary recordRecentPrototype:prototype ofType:DEPatchTypeFromDEPatchPickerType(patchPickerType)];

  switch (patchPickerType) {
    case DEPatchPickerTypePatch:
      if ([prototype isEqualToString:DEPatchPrototypeLayerPluginVariableFont]) {
        // A fake builtin: run the Variable Font Selector, which generates and
        // inserts a JavaScript patch. The editor is the layerDelegate.
        [self.layerDelegate patchPickerController:self shouldRunPluginWithPrototype:prototype];
      } else if ([prototype isEqualToString:DEPatchPrototypeJavascript]) {
        [self.graphDelegate patchPickerControllerInsertDefaultTemplateScript:self
                                                                selectedMain:main
                                                    analyticsExtraDataFields:analyticsExtraDataFields];
      } else {
        if (!_portToConnectTo) {
          _portToConnectTo = controller.port;
        }
        [self.graphDelegate patchPickerController:self
                                      didPickMain:main
                   suggestedInsertedPortToConnect:suggestedInsertedPortToConnect
                                           action:action
                         analyticsExtraDataFields:analyticsExtraDataFields];
      }
      [self.editorInterface showPatchEditorIfNeeded];
      break;

    case DEPatchPickerTypeLayer:
      if (main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseLiveImageFile) {
        [self.layerDelegate patchPickerController:self shouldChooseImageAndInsertPatch:main asLiveImage:YES];
      } else if (main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseImageFile) {
        [self.layerDelegate patchPickerController:self shouldChooseImageAndInsertPatch:main asLiveImage:NO];
      } else if (main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseVideoFile) {
        [self.layerDelegate patchPickerController:self shouldChooseVideoAndInsertPatch:main asLiveFile:NO];
      } else {
        [self.layerDelegate patchPickerController:self
                                      didPickMain:main
                   suggestedInsertedPortToConnect:nil
                                           action:action
                         analyticsExtraDataFields:@{}];
      }
      [self.graphDelegate patchPickerControllerDidInsertNonPatch];
      break;
    default:
      break;
  }

  [self _handleClose];
}

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
            didChooseDeleteComponent:(DEPatchLibraryMain *)main
                              ofType:(DEPatchPickerType)patchPickerType
                    withSuccessBlock:(void (^)())onSuccess
{
  switch (patchPickerType) {
    case DEPatchPickerTypePatch:
      [self.graphDelegate patchPickerController:self didChooseDeleteComponent:main withSuccessBlock:onSuccess];
      break;

    case DEPatchPickerTypeLayer:
      [self.layerDelegate patchPickerController:self didChooseDeleteComponent:main withSuccessBlock:onSuccess];
      break;
    default:
      // Do nothing here
      break;
  }
}

- (void)patchPickerPopoverControllerDeselectedMain:(DEPatchPickerPopoverViewController *)controller
{
  [self.graphDelegate patchPickerControllerDeselectedMain:self];
}

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                 changedSelectedMain:(DEPatchLibraryMain *)main
                   isPatchSuggestion:(BOOL)isPatchSuggestion
      suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect
{
  if (!_portToConnectTo) {
    _portToConnectTo = controller.port;
  }
  [self.graphDelegate patchPickerController:self
                        changedSelectedMain:main
                          isPatchSuggestion:isPatchSuggestion
                                isReplacing:_isReplacing
             suggestedInsertedPortToConnect:_isReplacing ? nil : suggestedInsertedPortToConnect];
}

- (void)patchPickerPopoverControllerCancelled:(DEPatchPickerPopoverViewController *)controller
{
  [self _handleCancel];
}

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                        didChangeTab:(DEPatchPickerType)tab
{
  _isSwitchingTab = YES;
  // Always notify our graph delegate (if we have one) that the tab changed
  [self.graphDelegate patchPickerControllerSwitchedToTab:tab];
  if (tab == DEPatchPickerTypeLayer && !_panel) {
    [self _detachPopover];
  } else {
    [self _reconfigurePopoverControllers];
    if (tab == DEPatchPickerTypePatch) {
      if (CGPointEqualToPoint(_insertionPoint, CGPointZero)) {
        CGRect frame = [NSApp.mainWindow convertRectFromScreen:_panel.frame];
        _insertionPoint = [self.graphDelegate patchPickerControllerSwitchedToPatches:self relativeToFrame:frame];
      } else {
        [self.graphDelegate patchPickerControllerSwitchedToPatches:self atPoint:_insertionPoint];
      }
    }
  }
  _isSwitchingTab = NO;
}

- (nullable DEPatchInstance *)patchPickerPopoverControllerDidRequestCurrentlySelectedPatch:
  (nonnull DEPatchPickerPopoverViewController *)controller
{
  return [self _getCurrentlySelectedPatch];
}

- (nullable DPair<DEPatchInstance *, DEPatchInstance *> *)
  patchPickerPopoverControllerDidRequestCurrentlySelectedConnectedPatches:
    (DEPatchPickerPopoverViewController *)controller
{
  DEEditor *editor = self.editorInterface.editor;
  DEConnectionModel *connection = [self _getCurrentlySelectedConnectionModelWithEditor:editor];
  if (!connection) {
    return nil;
  }

  NSArray<NSNumber *> *patchIdentifiers = @[ @(connection.fromPatch), @(connection.toPatch) ];
  auto *connectedPatches = [editor.currentContainer.patchGraph findPatchesWithIdentifiers:patchIdentifiers];

  if (connectedPatches.count != 2) {
    return nil;
  }

  return [DPair newWithFirst:connectedPatches.firstObject second:connectedPatches.lastObject];
}

- (nullable DPair<DEPortModel *, DEPortModel *> *)patchPickerPopoverControllerDidRequestConnectedPorts:
  (DEPatchPickerPopoverViewController *)controller
{
  DEEditor *editor = self.editorInterface.editor;
  DEConnectionModel *connection = [self _getCurrentlySelectedConnectionModelWithEditor:editor];
  if (!connection) {
    return nil;
  }

  NSArray<NSNumber *> *portIdentifiers = @[ @(connection.fromPort), @(connection.toPort) ];
  __block DEPortModel *inputPort = nil;
  __block DEPortModel *outputPort = nil;
  [editor.currentContainer.patchGraph
    findPortsWithIdentifiers:portIdentifiers
              withFoundBlock:^(DEPortModel *port, DEPatchModel *owner, BOOL isInput, NSUInteger idx) {
                if (isInput) {
                  inputPort = port;
                } else {
                  outputPort = port;
                }
              }];

  if (!inputPort || !outputPort) {
    return nil;
  }

  return [DPair newWithFirst:outputPort second:inputPort];
}

- (nullable DEConnectionModel *)_getCurrentlySelectedConnectionModelWithEditor:(DEEditor *)editor
{
  DEEditorFocus *editorFocus = editor.focus;

  DEPortModel *currentlySelectedPort = [self _getCurrentlySelectedPort];
  if (!currentlySelectedPort) {
    return nil;
  }

  BOOL selectedPortIsInput = NO;
  if (editorFocus.target == DEEditorFocusTargetInputPortDot ||
      editorFocus.target == DEEditorFocusTargetInputPortValue) {
    selectedPortIsInput = YES;
  } else if (editorFocus.target == DEEditorFocusTargetOutputPortDot) {
    selectedPortIsInput = NO;
  }

  DEConnectionModel *connection = nil;

  if (selectedPortIsInput) {
    connection = [editor.currentContainer.patchGraph findConnectionToInputPort:currentlySelectedPort.identifier];
  } else {
    auto *outConnections =
      [editor.currentContainer.patchGraph findConnectionsFromOutputPort:currentlySelectedPort.identifier];
    // There is one output connection and it's to the parent
    if (outConnections.count == 1) {
      connection = outConnections[0];
    }
  }

  return connection;
}

- (nullable DEPortModel *)patchPickerPopoverControllerDidRequestCurrentlySelectedInputPort:
  (nonnull DEPatchPickerPopoverViewController *)controller
{
  DEPortModel *selectedPort;
  DEEditorFocus *editorFocus = self.editorInterface.editor.focus;

  if (editorFocus.target == DEEditorFocusTargetInputPortDot ||
      editorFocus.target == DEEditorFocusTargetInputPortValue) {
    selectedPort = [self _getCurrentlySelectedPort];
  }

  return selectedPort;
}

- (nullable DEPortModel *)patchPickerPopoverControllerDidRequestCurrentlySelectedOutputPort:
  (nonnull DEPatchPickerPopoverViewController *)controller
{
  DEPortModel *selectedPort;
  DEEditorFocus *editorFocus = self.editorInterface.editor.focus;

  if (editorFocus.target == DEEditorFocusTargetOutputPortDot) {
    selectedPort = [self _getCurrentlySelectedPort];
  }

  return selectedPort;
}

- (nullable DEPatchInstance *)_getCurrentlySelectedPatch
{
  DEEditor *editor = self.editorInterface.editor;
  DEEditorFocus *editorFocus = editor.focus;
  const auto selectedPatches =
    [editor.currentContainer.patchGraph findPatchesWithIdentifiers:editorFocus.selectedPatches];

  if ([selectedPatches count] == 1) {
    DEIdentifier selectedPatchID = selectedPatches.firstObject.identifier;
    DEPatchInstance *selectedPatchInstance =
      [editor.currentContainer.patchGraph findPatchWithIdentifier:selectedPatchID];
    DEReportMustFixIfNil(selectedPatchInstance, @"Patch with id:%llu not found", selectedPatchID);
    return selectedPatchInstance;
  }
  return nil;
}

- (nullable DEPortModel *)_getCurrentlySelectedPort
{
  __block DEPortModel *selectedPort;
  DEEditor *editor = self.editorInterface.editor;
  DEIdentifier selectedPortID = editor.focus.selectedPort;
  [editor.currentContainer.patchGraph
    findPortWithIdentifier:selectedPortID
            withFoundBlock:^(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
              selectedPort = port;
            }];
  return selectedPort;
}

- (void)_handleCancel
{
  [self.graphDelegate patchPickerControllerCancelled:self];
  [self _handleClose];
}

- (void)trackCancellationOfPickerForAnalytics
{
  // Notify for any logging
  [_patchSuggestionsLoggingProvider
    loggingProviderPatchPickerCancelledWithoutSelectingPatch:self.currentLoggingContext];
}

- (void)_handleClose
{
  // Could be in _popover
  [self _closePopover];

  // Could be in _panel
  if (self->_panel) {
    [self->_panel close];
    self->_panel = nil;
  }

  // If our popover is closed while showing a custom section UI, make sure we
  // notify the section that it is no longer going to be visible
  if (auto displayedSection =
        DESafeCastToProtocol(_displayedAdditionalSection, DEPatchPickerSectionControllerProvidesUI)) {
    [displayedSection sectionWillDisappear];
    [displayedSection sectionDidDisappear];
  }
  // Clear out any additional state
  _displayedAdditionalSection = nil;
}

- (void)_closePopover
{
  if (_popover) {
    [_popover close];
    _popover = nil;
  }
}

- (BOOL)doesPatchHaveUpgrade:(id<DEPatchMain>)main
{
  DEComponentAndValues *componentAndValues = DESafeCastToClass(main, DEComponentAndValues);
  if (componentAndValues != nil) {
    return [_upgradeController prototypeUpdatesAvailable:componentAndValues.prototype];
  }

  return NO;
}

- (void)patchPickerPopoverControllerUpdateComponents
{
  [self _closePopover];
  [_editorInterface showUpgradeSheet:DEUpgradeEntrypointPatchPicker];
}

- (BOOL)currentContainerIsRoot
{
  return self.editorInterface.currentContainerIsRoot;
}

- (BOOL)canBeginInsertion
{
  // If we're displaying an additional section, ask the section if it should close
  if (_displayedAdditionalSection) {
    return [_displayedAdditionalSection shouldClosePickerWhenClickingOutside];
  }
  return YES;
}

- (void)setInsertionPointForJSPatchInsertion:(CGPoint)point
{
  _insertionPoint = point;
}

#pragma mark - Additional Section Delegate API

- (void)patchPickerDidSwitchToDefaultSections
{
  _displayedAdditionalSection = nil;
}

- (void)patchPickerDidSwitchToAdditionalSection:(id<DEPatchPickerSectionController>)section
{
  _displayedAdditionalSection = section;
}

#pragma mark - DEPatchPickerSectionControllerPickerInterface

- (DEModelController *)modelController
{
  return _modelController;
}

- (BOOL)isInsertingIntoComponent
{
  return !self.currentContainerIsRoot;
}

- (DEPortModel *)portForInsertion
{
  return _portToConnectTo;
}

- (DEDeviceInfo *)currentDevice
{
  return _modelController.device;
}

- (BOOL)includeHiddenItems
{
  return self.currentViewController.showHidden;
}

- (DESystemLookup *)systemLookup
{
  return _patchLibrary.systemLookup;
}

- (void)cancelInsertion
{
  [self _handleCancel];
}

- (void)commitInsertion
{
  if (_graphDelegate) {
    [_graphDelegate patchPickerControllerShouldCommitCurrentInsertionState:self];
  } else if (_layerDelegate) {
    [_layerDelegate patchPickerControllerShouldCommitCurrentInsertionState:self];
  }
  [self _handleClose];
}

- (NSMenu *)layerSelectMenuForCurrentContainerWithTarget:(id)target action:(SEL)action
{
  DEDropdownMenu m = menuItemsForLayersOfContainer(DEIdentifierInvalid,
                                                   self.editorInterface.currentContainerInsertionModel.patch,
                                                   _modelController.composition,
                                                   target,
                                                   action);
  return m.menu;
}

- (nullable NSString *)prototypeOfPatchInCurrentContainer:(DEIdentifier)patchIdentifier
{
  DEPatchModel *const found =
    [_editorInterface.currentContainerInsertionModel.patch.patchGraph findPatchWithIdentifier:patchIdentifier];
  return found.prototype;
}

- (NSWindow *)mainEditorWindow
{
  if (_popover) {
    return _popover.contentViewController.view.window.parentWindow;
  }
  return _panel.parentWindow;
}

#pragma mark - DEPatchPickerSectionControllerUIPickerInterface

- (void)updateSelectionState:(id<DEPatchPickerSectionSelectionState>)newState
{
  [self.additionalSectionDelegate insertionController:self didUpdateSelectionStateForAdditionalSection:newState];
}

#pragma mark - NSPopoverDelegate

- (BOOL)popoverShouldClose:(NSPopover *)popover
{
  return [self canBeginInsertion];
}

- (void)popoverWillClose:(NSNotification *)notification
{
  // If we didn't handle the close already, then this is likely because the user clicked outside the popover causing
  // it to close, or tabbed to the layer picker, detaching the popover. In this case, we should consider this a cancellation.
  if (_popover) {
    [_popover close];
    _popover = nil;
    if (!_isSwitchingTab) {
      // Notify if we are closing, but not when we switch tabs
      [_patchSuggestionsLoggingProvider cleanupLoggingStateForClosedPicker];
      [self _handleCancel];
    }
  }
}

#pragma mark - NSWindowDelegate

- (void)windowWillClose:(NSNotification *)notification
{
  // If we didn't handle the close already, then this is likely because the user clicked outside the popover causing
  // it to close. Make sure we nil out the panel, so it does not exist next time.
  if (_panel) {
    // Do not call [_panel close] as that will cause this to enter an infinite loop.
    _panel = nil;
    if (!_isSwitchingTab) {
      // Notify if we are closing, but not when we switch tabs
      [_patchSuggestionsLoggingProvider cleanupLoggingStateForClosedPicker];
      [self _handleCancel];
    }
  }
}

#pragma mark - Analytics Helpers

- (void)startNewPatchPickerSession
{
  _currentPickerSessionIdentifier = NSUUID.UUID.UUIDString;
}

- (id<DEPatchSuggestionsLoggingContext>)currentLoggingContext
{
  return self;
}

- (NSString *)documentIdentifier
{
  DEReportMustFixIfNil(_editorInterface.documentIdentifier, @"Document Identifier is missing");
  return _editorInterface.documentIdentifier;
}

- (nullable NSString *)pixelcloudCode
{
  return _editorInterface.pixelcloudShortCode;
}

- (nullable NSString *)previousDocumentIdentifier
{
  return _editorInterface.previousDocumentIdentifier;
}

- (NSString *)patchPickerSessionIdentifier
{
  return _currentPickerSessionIdentifier;
}

- (NSString *)suggestionIdentifier
{
  return _currentSuggestionSessionIdentifier;
}

- (DEPatchPickerType)pickerType
{
  auto target = self.popoverController ?: self.panelController;
  if (target) {
    return [target activeTab];
  }
  // For cases where we might be logging *during* initialization of our panel/popover
  return _initialConfiguredType;
}

@end
