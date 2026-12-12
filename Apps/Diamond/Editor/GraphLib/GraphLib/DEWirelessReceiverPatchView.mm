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

#import "DEWirelessReceiverPatchView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Log/DLog.h>
#import <Model/DEComposition.h>
#import <Model/DEGlobalVariableConnection.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Model/DEWirelessReceiverOrigin+GlobalVariables.h>
#import <OrigamiStyles/DEColor.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

#import "DEWirelessReceiverConnectionRequest.h"

@interface DEWirelessReceiverPatchView ()

@end

/*
 +-------------------------------------------------+
 |               Broadcaster Name (Menu Caret)     |
 +-----+-------------------------------------+-----+
 | ((( |                               Value |  X  |
 +-----+-------------------------------------+-----+
 */

@interface DEWirelessReceiverPatchView () <NSGestureRecognizerDelegate>
@end

@implementation DEWirelessReceiverPatchView {
  DEImageView *_wirelessIconImageView;
  NSImage *_wirelessReceiverArrowImage;
  CALayer *_wirelessReceiverArrowImageLayer;
  DEIdentifier _broadcasterId;
}

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];

  _wirelessIconImageView = [[DEImageView alloc] initWithFrame:NSZeroRect];
  _wirelessIconImageView.userInteractionEnabled = NO;
  [self addSubview:_wirelessIconImageView];

  _wirelessReceiverArrowImageLayer = [CALayer new];
  [_wirelessReceiverArrowImageLayer de_disableActions];
  _wirelessReceiverArrowImage = [self.class bundleImageNamed:@"Arrows"];
  [_wirelessReceiverArrowImageLayer setContentsGravity:kCAGravityCenter];

  [self.layer addSublayer:_wirelessReceiverArrowImageLayer];

  const auto simpleClickRecognizer =
    [[DESimpleClickGestureRecognizer alloc] initWithTarget:self action:@selector(singleClickChangeBroadcaster:)];
  simpleClickRecognizer.delegate = self;
  [self addGestureRecognizer:simpleClickRecognizer];

  _broadcasterId = DEIdentifierInvalid;
}

- (void)mountPatch:(DEPatchInstance *)patch
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, patch);
  [super mountPatch:patch];

  [self updatePatchIcon];
}

- (void)singleClickChangeBroadcaster:(DESimpleClickGestureRecognizer *)recognizer
{
  if (![self.delegate canEditCurrentContainer]) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    DEDropdownMenu menu = [self createReceiverMenu];
    [menu.menu de_popUpMenuPositioningItem:menu.selectedItem atLocation:CGPointZero inView:_headerTextField];
  }
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  if ([gestureRecognizer isKindOfClass:[DESimpleClickGestureRecognizer class]] &&
      gestureRecognizer.action == @selector(singleClickChangeBroadcaster:)) {
    const CGPoint clickPoint = [gestureRecognizer locationInView:self];
    return CGRectContainsPoint(super.headerBackgroundLayer.frame, clickPoint);
  }
  return [super gestureRecognizerShouldBegin:gestureRecognizer];
}

- (void)recreateInputPortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // this patch doesn't show input ports regardless of if debugging preferences to hide are on
  [self recreateOutputPortsIfNecessary:patchLayout];
}

- (void)updateAllViewContentsScale
{
  [super updateAllViewContentsScale];

  [_wirelessReceiverArrowImageLayer
    setContents:[_wirelessReceiverArrowImage layerContentsForContentsScale:self.contentsScale]];
  _wirelessReceiverArrowImageLayer.contentsScale = self.contentsScale;
}

- (void)remeasureTitleAndBackground:(DEDefaultPatchViewLayout *)patchLayout
{
  [super remeasureTitleAndBackground:patchLayout];
  _wirelessIconImageView.frame = patchLayout.wirelessImageFrame;
  _wirelessReceiverArrowImageLayer.frame = patchLayout.wirelessReceiverArrowFrame;
}

- (void)changeHeaderEditableIfNecessary
{
  // the user will never be able to edit the title
  _headerTextField.editable = NO;
}

- (void)updatePatchIcon
{
  NSImage *icon = nil;
  if (deColorEnabled()) {
    if (self.patch.isGlobalWirelessReceiver) {
      icon = [NSImage imageWithSystemSymbolName:@"globe" accessibilityDescription:@"Global Receiver"];
    } else {
      icon = [NSImage imageWithSystemSymbolName:@"wave.3.left" accessibilityDescription:@"Local Receiver"];
    }
    icon =
      [icon imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:16.
                                                                                         weight:NSFontWeightRegular]];
    // Also set the color with the image view tint.
    _wirelessIconImageView.contentTintColor = [NSColor secondaryLabelColor];
  } else {
    // NOTE: REMOVE THESE IMAGES WHEN DELETING THIS CODE.
    if (self.patch.isGlobalWirelessReceiver) {
      icon = [self.class bundleImageNamed:@"GlobalVariable"];
    } else {
      icon = [self.class bundleImageNamed:@"WirelessReceiver"];
    }
    // Make sure color is not set, in case changing from new colors back to old.
    _wirelessIconImageView.contentTintColor = nil;
  }
  _wirelessIconImageView.image = icon;

  [self updateAllViewContentsScale];
}

- (void)updateTitleAndSubtitleIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // Update the title from the layout. The layout computes the title based on
  // the current wireless broadcast state via receiverOriginForReceiverPatch:.
  if (patchLayout.title != nil && ![_headerTextField.stringValue isEqualToString:patchLayout.title]) {
    _headerTextField.stringValue = patchLayout.title;
  }
}

// This method checks if the given wireless receiver is connected to one of the global broadcasters that currently exists in the document.
- (BOOL)wirelessReceiverIsConnected:(NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasters
                      viaConnection:(DEGlobalVariableConnection *)connection
{
  for (DEWirelessReceiverOrigin *receiverOrigin in globalBroadcasters) {
    if ([[receiverOrigin getNameOfWirelessReceiverOrigin] isEqualToString:connection.patchName] &&
        [[receiverOrigin getTypeOfWirelessReceiverOrigin] isEqual:connection.patchTypeInfo]) {
      return YES;
    }
  }
  return NO;
}

- (DEDropdownMenu)createReceiverMenu
{
  DEWirelessReceiverOrigin *receiverOrigin = [_wirelessBroadcastState receiverOriginForReceiverPatch:self.patchID];
  std::vector<DEDropdownMenuItem> items;

  // Grab all of the local and global broadcasters
  auto *const patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DEDefaultPatchViewLayout);
  NSArray<DEWirelessReceiverOrigin *> *localWirelessBroadcasters = [patchLayout localBroadcasters];
  NSArray<DEWirelessReceiverOrigin *> *globalWirelessBroadcasters = [patchLayout globalBroadcasters];

  DEGlobalVariableConnection *receiverConnection =
    [[DEGlobalVariableConnection alloc] initWithPatchName:self.patch.name patchTypeInfo:self.patch.inputs[0].typeInfo];
  BOOL isConnected = [self wirelessReceiverIsConnected:globalWirelessBroadcasters viaConnection:receiverConnection];
  BOOL connectedToNone = NO;

  NSString *noBroadcasterTitle = NSLocalizedString(@"None", @"");
  NSInteger currentIndex = 0;
  NSInteger selectionIndex = 0;

  const auto addTitle = [&](NSString *title) {
    items.push_back({
      title,
      nil,
      nil,
    });
    // Increment our index here so the title doesn't affect it
    currentIndex++;
  };

  if (self.patch.isGlobalWirelessReceiver && !isConnected) {
    // display "None" option that is selectable
    DEWirelessReceiverConnectionRequest *connectionRequest =
      [DEWirelessReceiverConnectionRequest noneWithNoBroadcasterName:@"None"];
    DEWirelessReceiverOrigin *noneReceiverOrigin =
      [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:@"None"
                                                 broadcasterPatchTypeInfo:self.patch.inputs[0].typeInfo
                                                                container:self.currentContainer.prototype];
    items.push_back({@"None", nil, connectionRequest, 1});
    // Check if this option is selected
    if ([noneReceiverOrigin isSelected:receiverOrigin]) {
      selectionIndex = currentIndex;
      connectedToNone = YES;
    }

    currentIndex++;
  } else if (!receiverOrigin) {
    // display "None" option that is not selectable
    addTitle(noBroadcasterTitle);
    connectedToNone = YES;
  }

  // First populate the available local broadcasters
  if (localWirelessBroadcasters.count > 0) {
    // Push back Local menu title
    addTitle(@"Local Variables");

    for (DEWirelessReceiverOrigin *localBroadcaster in localWirelessBroadcasters) {
      // Get the name of the broadcaster
      NSString *broadcasterName = [localBroadcaster getNameOfWirelessReceiverOrigin];
      // Get the connection request for this local broadcaster by looking it up with the broadcasters identifier
      DEIdentifier broadcasterIdentifier = [localBroadcaster getIdentifierOfLocalWirelessReceiverOrigin];
      DEWirelessReceiverConnectionRequest *connectionRequest =
        [DEWirelessReceiverConnectionRequest localBroadcasterWithBroadcasterPatchIdentifier:broadcasterIdentifier];

      items.push_back({broadcasterName, nil, connectionRequest, 1});
      if ([localBroadcaster isSelected:receiverOrigin]) {
        selectionIndex = currentIndex;
      }
      currentIndex++;
    }
    if (globalWirelessBroadcasters.count > 0) {
      // Add a separator
      items.push_back(DEDropdownMenuItem::separator());
      currentIndex++;
    }
  }

  // Next populate the available global broadcasters
  // We should display the list of global variables if there are available global broadcasters in the document, or if the current receiver is global.  This will handle the case where a global broadcaster changes its name/type/scope and disconnects from its global receiver, but we still want to display the name of the last connected global broadcaster on the receiver list, since the wireless receiver does not change its scope in any of these cases.
  if (globalWirelessBroadcasters.count > 0 || self.patch.isGlobalWirelessReceiver) {
    // Push back Local menu title
    addTitle(@"Global Variables");

    if (!isConnected && !connectedToNone && self.patch.isGlobalWirelessReceiver) {
      // The wireless receiver is currently not connected to a global broadcaster so display the most recent connected global broadcaster in the list as being currently selected
      DEWirelessReceiverOrigin *currentReceiverOrigin =
        [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:self.patch.name
                                                   broadcasterPatchTypeInfo:self.patch.inputs[0].typeInfo
                                                                  container:self.currentContainer.prototype];
      globalWirelessBroadcasters = [globalWirelessBroadcasters arrayByAddingObject:currentReceiverOrigin];
      // If there is no receiver origin, this receiver is in the same container as the broadcaster.  Add a value to receiver origin so the most recent connected global broadcaster is selected.
      if (!receiverOrigin) {
        receiverOrigin = currentReceiverOrigin;
      }
    }

    for (DEWirelessReceiverOrigin *globalBroadcaster in globalWirelessBroadcasters) {
      // Get the name of the broadcaster
      NSString *broadcasterName = [globalBroadcaster getNameOfWirelessReceiverOrigin];
      DETypeInfo *broadcasterTypeInfo = [globalBroadcaster getTypeOfWirelessReceiverOrigin];
      DEWirelessReceiverConnectionRequest *connectionRequest =
        [DEWirelessReceiverConnectionRequest globalBroadcasterWithBroadcasterPatchName:broadcasterName
                                                              broadcasterPatchTypeInfo:broadcasterTypeInfo];

      items.push_back({broadcasterName, nil, connectionRequest, 1});
      if ([globalBroadcaster isSelected:receiverOrigin]) {
        selectionIndex = currentIndex;
      }
      currentIndex++;
    }
  }
  const DEDropdownMenu menu =
    menuWithItems(items, self, @selector(selectOption:), selectionIndex, DEDropDownMenuToolTipTypeNone);
  return menu;
}

- (void)selectOption:(NSMenuItem *)option
{
  // No-op if already the selected broadcaster
  if (option.state == NSControlStateValueOn) {
    return;
  }
  DEWirelessReceiverConnectionRequest *request = option.representedObject;
  [request
    matchLocalBroadcaster:^(DEIdentifier broadcasterPatchIdentifier) {
      if (broadcasterPatchIdentifier != self->_broadcasterId) {
        [self.delegate wirelessReceiver:self.patchID shouldConnectToBroadcaster:broadcasterPatchIdentifier];
      }
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo) {
      // set the name and type to match
      [self.delegate wirelessReceiverShouldConnectToGlobalBroadcasterWithType:broadcasterPatchTypeInfo
                                                                      andName:broadcasterPatchName
                                                                     forPatch:self.patchID];
    }
    none:^(NSString *noBroadcasterName) {
      // remove all connections and display the name as "None"
      [self.delegate globalWirelessReceiverRemoveConnection:self.patchID];
    }];
}

- (void)mouseDownOnPatch:(DESimpleMouseDownGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateBegan) {
    const CGPoint clickPoint = [recognizer locationInView:self];

    if (CGRectContainsPoint(_wirelessIconImageView.frame, clickPoint)) {
      [self updateBroadcasterId];
      if (_broadcasterId != DEIdentifierInvalid) {
        [self.delegate wirelessReceiver:self.patchID shouldFocusBroadcaster:_broadcasterId];
      }
    } else {
      [super mouseDownOnPatch:recognizer];
    }
  }
}

- (void)updateBroadcasterId
{
  if (_broadcasterId == DEIdentifierInvalid) {
    DEWirelessReceiverOrigin *receiverOrigin = [_wirelessBroadcastState receiverOriginForReceiverPatch:self.patchID];
    [receiverOrigin
      matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
        self->_broadcasterId = broadcasterPatchIdentifier;
      }
          globalBroadcaster:nil
                exposedPort:nil];
  }
}

@end
