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

#import "DELayerIDValueViewController.h"

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEDragDropLayerValueHandler.h>
#import <EditorLib/DEDragDropValueView.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorLayerIDUtils.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

@interface DELayerIDValueViewController () <DEModelObserver, DEDragDropValueViewDelegate, NSMenuDelegate>
@property (strong) DEDragDropValueView *view;
@end

@implementation DELayerIDValueViewController {
  DEIdentifier _currentContainerID;
  DEIdentifier _layerID;
  DEExtendableTextField *_valueTextField;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  NSString *_selectedLayerName;
  NSTextAlignment _alignment;
  NSMenu *_menu;
}
@dynamic view;

- (instancetype)initWithPort:(DEPortModel *)model
                  identifier:(DEIdentifier)identifier
                     isInput:(BOOL)isInput
                    location:(DEPortValueLocation)location
                  customSize:(std::optional<CGSize>)customSize
                bindingModel:(DEPortBindingModel *)bindingModel
                       style:(const DEPortValueComponentStylingAttributes &)style
                   component:(NSUInteger)component
                     editing:(BOOL)editing
              editingSubport:(NSUInteger)editingSubport
          currentContainerID:(DEIdentifier)currentContainerID
             modelController:(DEModelController *)modelController
                        path:(DEComponentIndexPath *)path
             resourceManager:(DEResourceManager *)resourceManager
              valueFormatter:(DEValueFormatter *)valueFormatter
         overrideHiddenValue:(BOOL)overrideHiddenValue
         shouldOverrideValue:(BOOL)shouldOverrideValue
               overrideValue:(DEValue *)overrideValue
{
  self = [super initWithPort:model
                  identifier:identifier
                     isInput:isInput
                    location:location
                  customSize:customSize
                bindingModel:bindingModel
                       style:style
                   component:component
                     editing:editing
              editingSubport:editingSubport
          currentContainerID:currentContainerID
             modelController:modelController
                        path:path
             resourceManager:resourceManager
              valueFormatter:valueFormatter
         overrideHiddenValue:overrideHiddenValue
         shouldOverrideValue:shouldOverrideValue
               overrideValue:overrideValue];

  if (!self) {
    return nil;
  }

  _alignment = isInput ? NSTextAlignmentLeft : NSTextAlignmentRight;
  _currentContainerID = currentContainerID;
  [self.modelController addModelObserver:self];

  return self;
}

- (void)subclassConfigureLoadedView
{
  DEDragDropValueView *const dragDropValueView =
    [[DEDragDropValueView alloc] initWithFrame:self.view.frame
                                      delegate:self
                                   dropHandler:[DEDragDropLayerValueHandler new]];
  [self.view addSubview:dragDropValueView];

  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  [_valueTextField setEnabled:self.isEnabled];
  [_valueTextField setEditable:NO];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  [_valueTextField setUseShadowTruncation:YES];
  [_valueTextField setExtended:self.isExtended];
  [dragDropValueView addSubview:_valueTextField];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clickedLayer:)];
  [_valueTextField addGestureRecognizer:_clickGestureRecognizer];

  [self layoutDisplayValue];
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_valueTextField setEditingBackgroundColor:[NSColor whiteColor]];
  [_valueTextField setEditingForegroundColor:[NSColor blackColor]];
  [_valueTextField setFont:style.font];
  [_valueTextField setTextTruncationFadeoutColor:style.parentBackground];
  [_valueTextField setTextTruncationShadowColor:style.textTruncationShadowColor];
  [self setStyleForExtendableTextField:_valueTextField isExtended:self.isExtended baseStyle:style];
}

+ (BOOL)supportsCustomSize
{
  return YES;
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setFrameSize:viewSize];
  [_valueTextField setNeedsLayout];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  const CGFloat valueWidth = location == DEPortValueLocationExtendedSubport ? 65. : 40.;
  return {valueWidth, style.fieldHeight()};
}

- (void)dealloc
{
  [self.modelController removeModelObserver:self];
}

- (void)layoutDisplayValue
{
  _layerID = self.value.identifierValue;
  DEComposition *composition = self.modelController.composition;
  DEPatchContainer *currentContainer = [composition findContainer:_currentContainerID];
  _selectedLayerName = nameForLayerMenuItem(_layerID, currentContainer, composition);

  if (_valueTextField) {
    [_valueTextField setStringValue:_selectedLayerName];
    [_valueTextField setNeedsLayout];
  }
}

- (void)clickedLayer:(NSGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
    [self _showMenu];
  }
}

- (void)_showMenu
{
  DEComposition *composition = self.modelController.composition;
  DEPatchContainer *currentContainer = [composition findContainer:_currentContainerID];
  const DEDropdownMenu m =
    menuItemsForLayersOfContainer(_layerID, currentContainer, composition, self, @selector(layerIDMenuOptionPicked:));
  _menu = m.menu;
  _menu.delegate = self;
  [_menu de_popUpMenuPositioningItem:m.selectedItem atLocation:CGPointZero inView:self.view];
}

#pragma mark - NSMenuDelegate

- (void)menuWillOpen:(NSMenu *)menu
{
  self.isEditing = YES;
}

- (void)menuDidClose:(NSMenu *)menu
{
  self.isEditing = NO;
}

- (void)layerIDMenuOptionPicked:(NSMenuItem *)option
{
  if (![option.representedObject isKindOfClass:[NSNumber class]]) {
    DEReportMustFix(@"MenuItem representedObject should have been a number but it was %@",
                    [option.representedObject class]);
    return;
  }

  NSNumber *layerID = option.representedObject;
  DEValue *value = [DEValue valueWithUnstructured:layerID];
  [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.port.identifier];
}

- (BOOL)isExtendable
{
  return NO;
}

- (BOOL)isBordered
{
  return YES;
}

- (void)didSetIsExtended:(BOOL)isExtended withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setExtended:isExtended];
  [self setStyleForExtendableTextField:_valueTextField isExtended:isExtended baseStyle:style];
}

#pragma mark - DEDragDropValueViewDelegate

- (void)dragDropView:(DEDragDropValueView *)view didDropValue:(DEValue *)value
{
  // Notify that we've changed our value
  [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.port.identifier];
}

#pragma mark - DEModelObserver

- (void)modelController:(DEModelController *)modelController
   didUpdateComposition:(DEComposition *)updatedComposition
               withDiff:(DECompositionDiff *)diff
{
  if ([diff diffForChangedContainer:_currentContainerID] || diff.updatedComponents.count > 0) {
    self.value = [DEValue valueWithUnstructured:@(_layerID)];
  }
}

- (void)modelControllerDidUpdateExecutionContext:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
      didLoadSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController
    didUpdateSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController didUpdateResources:(DEResourceManager *)resourceManager
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdatePatchLoopCounts:(DIdentifierDictionary<NSNumber *> *)patchLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateLayerLoopCounts:(DIdentifierDictionary<NSNumber *> *)layerLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController didUpdateLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateBackwardsEdges:(NSArray<DEConnectionModel *> *)backwardsEdges
{
}

- (void)modelController:(DEModelController *)modelController didUpdateErrorPatches:(NSArray<NSNumber *> *)errorPatches
{
}

- (void)modelController:(DEModelController *)modelController
  didCommitValueForPortId:(DEIdentifier)portID
              commitValue:(nullable DEValue *)value
                 oldValue:(nullable DEValue *)oldValue
{
}

- (void)modelControllerDidAttemptToEditExternalComponent:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
      didAddConnections:(NSArray<DEConnectionModel *> *)connections
{
}

- (void)modelController:(DEModelController *)modelController
   didRemoveConnections:(NSArray<DEConnectionModel *> *)connections
{
}

@end
