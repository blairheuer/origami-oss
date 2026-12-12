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

#import "DEComponentPopoverPortDetailsViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <ViewUtils/DEEnumEditorView.h>
#import <ViewUtils/DEFormCheckboxField.h>
#import <ViewUtils/DEFormDropdownField.h>
#import <ViewUtils/DEFormEditableTitleField.h>
#import <ViewUtils/DEFormPortTagDropdownField.h>
#import <ViewUtils/DEFormRadioButtonField.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DYFormRowField.h>
#import <ViewUtils/DYFormTextView.h>
#import <diamond/utils/math.h>

#import "DEComponentPopoverDetailsViewController+DYLayout.h"
#import "DEComponentPopoverMinMaxFormField.h"
#import "DEComponentPopoverMutationController.h"
#import "DEComponentPopoverPortViewModel.h"
#import "DEEditableComponentWrapper.h"
#import "DEInspectorFieldHostView.h"

@interface DEComponentPopoverPortDetailsViewController () <DEComponentPopoverMutationObserver, DEEnumEditorViewDelegate>
@end

@implementation DEComponentPopoverPortDetailsViewController {
  DEPortModel *_port;
  DESelectedPortsProvider _selectedPortsProvider;
  BOOL _isInput;
  DEComponentPopoverMutationController *_mutationController;
  DEComponentPopoverPortViewModel *_viewModel;

  DEValueFormatter *_valueFormatter;
  DEResourceManager *_resourceManager;
  DEStyleLibrary *_styleLibrary;
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;

  // State for enum editor, because multiple controls need to communicate
  DEFormDropdownField *_defaultEnumValueField;
  DYScrollContainer *_currentContent;
  DYNode *_enumEditorNode;

  BOOL _needsReload;
}

- (instancetype)initWithPort:(DEPortModel *)port
       selectedPortsProvider:(DESelectedPortsProvider)selectedPortsProvider
                     isInput:(BOOL)isInput
          mutationController:(DEComponentPopoverMutationController *)mutationController
              valueFormatter:(DEValueFormatter *)valueFormatter
             resourceManager:(DEResourceManager *)resourceManager
            mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                styleLibrary:(DEStyleLibrary *)styleLibrary
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _port = port;
  _selectedPortsProvider = [selectedPortsProvider copy];
  _isInput = isInput;
  _mutationController = mutationController;
  _valueFormatter = valueFormatter;
  _resourceManager = resourceManager;
  _styleLibrary = styleLibrary;
  _mediaCoordinator = mediaCoordinator;

  // Our view model is used to configure initial state - once the view has loaded we will update properties on the model
  // but the UI will hold the state for us so we don't need to keep invalidating this view model
  _viewModel = [[DEComponentPopoverPortViewModel alloc] initWithPort:_port
                                                             isInput:_isInput
                                                   editableComponent:_mutationController.currentComponent];

  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  [_mutationController addObserver:self];
  [self _prepareContentViews];
}

- (void)_prepareContentViews
{
  auto __weak weakSelf = self;
  __weak DEComponentPopoverMutationController *mutationController = _mutationController;

  self.root.direction = DYContainerDirectionVertical;
  self.mainView.backgroundColor = [NSColor deWashLightest];

  // This form will be wrapped in a scroll container
  DYContainer *const formContent = [DYContainer newWithView:[DYView new]];
  formContent.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  DYConfigureContainerForComponentPopoverDetails(formContent);

  // Title
  DEFormTextField *const titleField = [[DEFormTextField alloc] initWithTitle:_port.name
                                                                 placeholder:@"Name"
                                                             onTextDidChange:nil
                                                             onDidEndEditing:^(NSString *name) {
                                                               if (auto strongSelf = weakSelf) {
                                                                 [mutationController mutatePort:strongSelf->_port
                                                                                 byUpdatingName:name];
                                                               }
                                                             }];
  DYNode *const titleFieldNode = [DYNode newWithView:(id<DYViewProtocol>)titleField];
  titleFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const titleFormRowField =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Name", @"Title for name of a component port"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                titleFieldNode);
  titleFormRowField.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:titleFormRowField];

  // Port Type
  DEFormDropdownField *const portTypeField = [[DEFormDropdownField alloc]
    initWithOptions:_viewModel.typeInfo.sortedTypeNames
           selected:_viewModel.typeInfo.selectedTypeString
           onChange:^(NSString *typeName, NSUInteger index) {
             if (auto strongSelf = weakSelf) {
               [mutationController mutatePort:strongSelf->_port
                               byUpdatingType:[strongSelf->_viewModel typeInfoForDisplayName:typeName]];
             }
           }];
  DYNode *const portTypeFieldNode = [DYNode newWithView:portTypeField];
  portTypeFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const portTypeFieldFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Type", @"Title for the type of a port"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                portTypeFieldNode);
  portTypeFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:portTypeFieldFormRow];

  // Work out what editor(s) we need to show for this type
  [_viewModel
    matchEnumType:^(NSArray<NSString *> *_Nonnull enumOptions, BOOL readOnlyOptions) {
      // Enum options, this requires a special control
      // Create default enum value field before enum field, so that it can set the default
      // if initializing the enum.
      self->_defaultEnumValueField =
        [[DEFormDropdownField alloc] initWithOptions:enumOptions
                                       selectedIndex:self->_port.defaultValue.integerValue
                                            onChange:^(NSString *typeName, NSUInteger index) {
                                              if (auto strongSelf = weakSelf) {
                                                [mutationController mutatePort:strongSelf->_port
                                                         bySettingDefaultValue:[DEValue valueWithInteger:index]];
                                              }
                                            }];

      if (!readOnlyOptions) {
        DEEnumEditorView *const enumEditor = [[DEEnumEditorView alloc] initWithOptions:enumOptions delegate:self];
        // We keep a reference to this node so we can setNeedsLayout to auto size on content changes
        self->_enumEditorNode = [DYNode newWithView:enumEditor];
        // Allow the enum editor the chance to size itself
        self->_enumEditorNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
        DYContainer *const enumEditorFormRow =
          DYMakeFormRowFieldContainer(NSLocalizedString(@"Options", @"Enum editor title"),
                                      DYFormRowFieldTitlePositionLeft,
                                      DYFormRowFieldStyleWide,
                                      self->_enumEditorNode);
        enumEditorFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
        [formContent addChild:enumEditorFormRow];
      }

      DYNode *const defaultEnumValueNode = [DYNode newWithView:(id<DYViewProtocol>)self->_defaultEnumValueField];
      defaultEnumValueNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
      DYContainer *const defaultEnumFormRow =
        DYMakeFormRowFieldContainer(NSLocalizedString(@"Default", @"Default value title"),
                                    DYFormRowFieldTitlePositionLeft,
                                    DYFormRowFieldStyleWide,
                                    defaultEnumValueNode);
      defaultEnumFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      [formContent addChild:defaultEnumFormRow];
    }
    defaultType:^(DEPortModel *_Nonnull port, DETypeInfo *_Nonnull typeInfo, DEValue *_Nonnull defaultValue) {
      // Default values, we just use inspector UI here
      const BOOL supportsMinAndMax = DEValueTypeSupportsMinAndMax(typeInfo.type, typeInfo.subtype);

      DEInspectorFieldHostView *const hostField = [[DEInspectorFieldHostView alloc]
        initWithTypeInfo:typeInfo
                   value:defaultValue
          valueFormatter:self->_valueFormatter
         resourceManager:self->_resourceManager
        mediaCoordinator:self->_mediaCoordinator
            styleLibrary:self->_styleLibrary
                onChange:^(DEValue *_Nullable value) {
                  if (auto strongSelf = weakSelf) {
                    DEValue *constrained = [self->_port.typeInfo valueAfterConstrainingToMinMax:value];
                    [mutationController mutatePort:strongSelf->_port bySettingDefaultValue:constrained];
                    return constrained;
                  }
                  return [DEValue nullValue];
                }];
      DYNode *const hostFieldNode = [DYNode newWithView:hostField];
      hostFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      DYContainer *const hostFieldFormRow =
        DYMakeFormRowFieldContainer(NSLocalizedString(@"Default", @"Title for then default value of a port"),
                                    DYFormRowFieldTitlePositionLeft,
                                    DYFormRowFieldStyleWide,
                                    hostFieldNode);
      hostFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      [formContent addChild:hostFieldFormRow];

      if (supportsMinAndMax) {
        // Min value
        DEComponentPopoverMinMaxFormField *const minField = [[DEComponentPopoverMinMaxFormField alloc]
          initWithFieldType:DEMinMaxFieldTypeMin
                   typeInfo:typeInfo
             valueFormatter:self->_valueFormatter
                   onChange:^(DEValue *_Nullable value) {
                     if (auto strongSelf = weakSelf) {
                       [mutationController mutatePort:strongSelf->_port byUpdatingMinValue:value];
                     }
                   }];
        DYNode *const minFieldNode = [DYNode newWithView:(id<DYViewProtocol>)minField];
        minFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
        DYContainer *const minFieldFormRow =
          DYMakeFormRowFieldContainer(NSLocalizedString(@"Min Value", @"Title for the minimum value of a port"),
                                      DYFormRowFieldTitlePositionLeft,
                                      DYFormRowFieldStyleWide,
                                      minFieldNode);
        minFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
        [formContent addChild:minFieldFormRow];

        // Max value
        DEComponentPopoverMinMaxFormField *const maxField = [[DEComponentPopoverMinMaxFormField alloc]
          initWithFieldType:DEMinMaxFieldTypeMax
                   typeInfo:typeInfo
             valueFormatter:self->_valueFormatter
                   onChange:^(DEValue *_Nullable value) {
                     if (auto strongSelf = weakSelf) {
                       [mutationController mutatePort:strongSelf->_port byUpdatingMaxValue:value];
                     }
                   }];
        DYNode *const maxFieldNode = [DYNode newWithView:(id<DYViewProtocol>)maxField];
        maxFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
        DYContainer *const maxFieldFormRow =
          DYMakeFormRowFieldContainer(NSLocalizedString(@"Max Value", @"Title for the maximum value of a port"),
                                      DYFormRowFieldTitlePositionLeft,
                                      DYFormRowFieldStyleWide,
                                      maxFieldNode);
        maxFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
        [formContent addChild:maxFieldFormRow];
      }
    }];

  // Tag picker
  DEFormPortTagDropdownField *const tagPickerField =
    [[DEFormPortTagDropdownField alloc] initWithTag:_port.tag
                                       tagIsEnabled:_viewModel.tagEnabledFilter
                                    tagSupportsType:_viewModel.portType
                                      onTagSelected:^(DEIdentifier tag, BOOL isCustom) {
                                        if (auto strongSelf = weakSelf) {
                                          [mutationController mutatePort:strongSelf->_port byUpdatingTag:tag];
                                        }
                                      }];
  DYNode *const tagPickerFieldNode = [DYNode newWithView:(id<DYViewProtocol>)tagPickerField];
  tagPickerFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const tagPickerFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Tag", @"Title for tag of a port"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                tagPickerFieldNode);
  tagPickerFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:tagPickerFormRow];

  // Category
  if (_viewModel.shouldShowCategory) {
    DEFormTextField *const categoryField = [[DEFormTextField alloc]
        initWithTitle:_viewModel.category
          placeholder:@"Category Name"
      onTextDidChange:nil
      onDidEndEditing:^(NSString *category) {
        if (auto strongSelf = weakSelf) {
          [mutationController mutatePorts:@[ strongSelf->_port ] byUpdatingCategory:category notify:YES];
        }
      }];
    DYNode *const categoryFieldNode = [DYNode newWithView:(id<DYViewProtocol>)categoryField];
    categoryFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
    DYContainer *const categoryFieldFormRow =
      DYMakeFormRowFieldContainer(NSLocalizedString(@"Category", @"Title for category of port"),
                                  DYFormRowFieldTitlePositionLeft,
                                  DYFormRowFieldStyleWide,
                                  categoryFieldNode);
    categoryFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:categoryFieldFormRow];
  }

  // Whether to hide the value in the patch view. We actually want to delete this setting, but
  // we aren't sure how used it is. For now, it is a one-way switch where you can unhide a
  // value but we don't show up for ports that already show their value. Maybe delete this
  // whole block of code in September 2020ish?
  BOOL valueIsHidden = _port.editorData.hiddenValue;
  if (valueIsHidden) {
    DEFormCheckboxField *const visibleField = [[DEFormCheckboxField alloc]
      initWithInitialValue:valueIsHidden
                  onChange:^(BOOL hideValue) {
                    if (auto strongSelf = weakSelf) {
                      [mutationController mutatePort:strongSelf->_port bySettingHideValue:hideValue];
                    }
                  }];
    DYNode *const visibleFieldNode = [DYNode newWithView:(id<DYViewProtocol>)visibleField];
    visibleFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
    DYContainer *const visibleFieldFormRow =
      DYMakeFormRowFieldContainer(NSLocalizedString(@"Hide Value", @"A checkbox label for configuring a port"),
                                  DYFormRowFieldTitlePositionLeft,
                                  DYFormRowFieldStyleWide,
                                  visibleFieldNode);
    visibleFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:visibleFieldFormRow];
  }

  // Loop Behavior
  if (_viewModel.shouldShowLoopBehavior) {
    DEPortLoopBehavior currentLoopBehavior = _port.loopBehavior;

    // Make sure that the current loop behavior is valid for inputs.
    switch (currentLoopBehavior) {
      case DEPortLoopBehavior::InputLoop:
        // If loop then keep as loop.
        break;
      case DEPortLoopBehavior::Default:
      case DEPortLoopBehavior::InputPassthrough:
      case DEPortLoopBehavior::OutputAppend:
      default:
        // Everything else is the old default passthrough.
        currentLoopBehavior = DEPortLoopBehavior::InputPassthrough;
        break;
    }

    DEFormRadioButtonField *const loopBehaviorField = [[DEFormRadioButtonField alloc]
      initWithInitialValue:@((NSUInteger)currentLoopBehavior)
                   options:@[
                     [[DEFormRadioButtonOption alloc]
                       initWithValue:@((NSUInteger)diamond::engine::PortLoopBehavior::InputPassthrough)
                               title:NSLocalizedString(@"Pass into Component", nil)
                            subtitle:
                              NSLocalizedString(
                                @"Makes the loop available inside the component without affecting the behavior outside the component.",
                                nil)],
                     [[DEFormRadioButtonOption alloc]
                       initWithValue:@((NSUInteger)diamond::engine::PortLoopBehavior::InputLoop)
                               title:NSLocalizedString(@"Loop the Component", nil)
                            subtitle:NSLocalizedString(@"The component will be evaluated for each item in the loop.",
                                                       nil)],
                   ]
                  onChange:^(id value) {
                    const auto updatedLoopBehavior = (diamond::engine::PortLoopBehavior)[value unsignedIntegerValue];
                    switch (updatedLoopBehavior) {
                      case diamond::engine::PortLoopBehavior::Default:
                      case diamond::engine::PortLoopBehavior::InputPassthrough:
                      case diamond::engine::PortLoopBehavior::InputLoop:
                        if (auto strongSelf = weakSelf) {
                          // Get current selection and apply to all selected ports
                          NSArray<DEPortModel *> *selectedPorts = strongSelf->_selectedPortsProvider();
                          [mutationController mutatePorts:selectedPorts bySettingLoopBehavior:updatedLoopBehavior];
                        }
                        break;
                      case diamond::engine::PortLoopBehavior::OutputAppend:
                      default:
                        DECReportMustFix(@"Attempted to set invalid PortLoopBehavior on input port.");
                        break;
                    }
                  }];
    loopBehaviorField.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    DYContainer *const loopBehaviorFormRow = DYMakeFormRowFieldContainer(NSLocalizedString(@"Loop Behavior", nil),
                                                                         DYFormRowFieldTitlePositionLeft,
                                                                         DYFormRowFieldStyleWide,
                                                                         loopBehaviorField.root);
    loopBehaviorFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:loopBehaviorFormRow];
  }

  // Documentation
  if (_viewModel.shouldShowDesciption) {
    DYFormTextView *const documentationField = [[DYFormTextView alloc] initWithText:_viewModel.about
                                                                        placeholder:@"Write description here\u2026"
                                                                    onTextDidChange:nil
                                                                    onDidEndEditing:^(NSString *about) {
                                                                      if (auto strongSelf = weakSelf) {
                                                                        [mutationController mutatePort:strongSelf->_port
                                                                               byUpdatingDocumentation:about];
                                                                      }
                                                                    }];
    DYTextViewNode *const documentationFieldNode = [DYTextViewNode newWithTextView:documentationField];
    documentationFieldNode.size = [DYSize W:DYDimension.Grow
                                          H:[DYDimension.Auto withMinValue:DYDefaultControlHeight() * 2]];
    DYContainer *const documentationFormRow =
      DYMakeFormRowFieldContainer(NSLocalizedString(@"Description", @"Title for the description of a component port"),
                                  DYFormRowFieldTitlePositionAbove,
                                  DYFormRowFieldStyleWide,
                                  documentationFieldNode);
    documentationFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:documentationFormRow];
  }

  // Finally make our scroll container
  _currentContent = [DYScrollContainer newWithContent:formContent];
  _currentContent.scrollView.drawsBackground = NO;
  _currentContent.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:_currentContent];
}

#pragma mark - DEComponentPopoverMutationObserver

- (void)componentPopoverDidMutateComponent:(DEEditableComponentWrapper *)component
                            insertionModel:(DEInsertionModel *)insertionModel
{
  // Update our view model so we have the latest data, but this shouldn't trigger a refresh in our UI
  _viewModel = [[DEComponentPopoverPortViewModel alloc] initWithPort:_port
                                                             isInput:_isInput
                                                   editableComponent:component];
}

- (void)componentPopoverReloadData
{
}

- (void)componentPopoverDidAddInputPorts:(NSArray<DEPortModel *> *)inputPorts
{
}

- (void)componentPopoverDidAddOutputPorts:(NSArray<DEPortModel *> *)outputPorts
{
}

- (void)componentPopoverDidAddExample:(DEPatchEditorDataLibraryInfoExample *)example
{
}

- (void)componentPopoverDidChangeCategory:(NSString *)newCategory
{
}

- (void)componentPopoverDidUpdatePortAfterMutations:(DEPortModel *)port
{
  if (port.identifier == _port.identifier) {
    // Work out what data is going to require us to reflow the UI - super simple and specific diff of the port
    // Most of the time we don't need to reflow because the edit *came* from UI, but sometimes things are affected by other changes.
    // In those cases it's easier for us to reflow the UI
    BOOL needsFormReload = NO;
    // If we have changed the type
    needsFormReload |= _port.typeInfo.type != port.typeInfo.type ||
      !DEValueSubtypesAreEqual(_port.typeInfo.subtype, port.typeInfo.subtype);
    // If min/max has changed (as a result of new constraints) we need to reload so all the fields get the right type info object
    needsFormReload |= port.typeInfo.minimumValue != _port.typeInfo.minimumValue ||
      port.typeInfo.maximumValue != _port.typeInfo.maximumValue;

    _port = port;
    _viewModel = [_viewModel modelWithUpdatedPort:port isInput:_isInput];

    if (needsFormReload) {
      // Reload our views
      [self _setNeedsFormReload];
    }
  }
}

- (void)_setNeedsFormReload
{
  _needsReload = YES;
  [self.view setNeedsLayout:YES];
}

- (void)viewWillLayout
{
  [super viewWillLayout];
  if (_needsReload) {
    _needsReload = NO;
    [self.root removeChild:_currentContent];
    [self _prepareContentViews];
  }
}

#pragma mark - Enum Editor

- (void)enumEditorView:(DEEnumEditorView *)enumEditorView
  movedOptionFromIndex:(NSUInteger)fromIndex
               toIndex:(NSUInteger)toIndex
{
  // See if we've moved our default option
  if (fromIndex == _defaultEnumValueField.indexOfSelectedItem) {
    [_defaultEnumValueField selectItemAtIndex:toIndex];
  }
}

- (void)enumEditorView:(DEEnumEditorView *)enumEditorView itemsChanged:(NSArray<NSString *> *)enumOptions
{
  [_mutationController mutatePort:_port byUpdatingEnumOptions:enumOptions];
  NSInteger newSelection = _defaultEnumValueField.indexOfSelectedItem;
  if (newSelection >= enumOptions.count) {
    newSelection = enumOptions.count > 0 ? enumOptions.count - 1 : -1;
  }
  [_defaultEnumValueField updateWithOptions:enumOptions selectedIndex:newSelection];
  [_enumEditorNode setNeedsLayout];
}

@end
