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

#import "DEDefaultPatchView.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DebugCore/DebugCore.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEEditorFocus+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPanGestureRecognizer.h>
#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEConnectionDraggingTarget.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortModel.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRTextLayer.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DCombinedEnumerator.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEPatchInfoDrawerView.h"

typedef NS_ENUM(NSUInteger, DEPatchViewPortVariance) {
  DEPatchViewPortVarianceNone,
  DEPatchViewPortVarianceInputs,
  DEPatchViewPortVarianceOutputs,
};

@interface DEDefaultPatchView () <NSGestureRecognizerDelegate, NSTextFieldDelegate>
/// Whether currently dragging the port count.
@property (nonatomic, readonly, assign) BOOL isDraggingPortCount;
/// The type of port count variance, none, inputs, or outputs.
@property (nonatomic, readonly, assign) DEPatchViewPortVariance portCountVariance;
/// Whether the patch has variable ports.
@property (nonatomic, readonly, assign) BOOL hasPortCountVariance;
/// The current number of variable ports.
@property (nonatomic, readonly, assign) NSUInteger variablePortCount;
/// makes the border between ports/title and preview layer smooth
@property (nonatomic, readonly) CAGradientLayer *previewLayerBorder;
/// icon for layer preview patches if applicable
@property (nonatomic, readonly) NSImageView *previewLayerIcon;
@property (nonatomic, readonly) DEPatchInstance *layerPatchInstance;
/// Whether to show the info drawer.
@property (nonatomic, readonly, assign) BOOL showInfoDrawer;
@end

@implementation DEDefaultPatchView {
  NSTextField *_subtitleTextField;
  CALayer *_changeNumPortsDragBackgroundLayer;
  CALayer *_changeNumPortsDragLayer;
  CALayer *_typeOptionLayer;
  NSImage *_typeOptionArrowsImage;
  CGRect _typeOptionRect;

  DEView *_portsContainerView;
  NSArray<DEPortModel *> *_inputPorts;
  NSArray<DEPatchPortView *> *_inputPortViews;
  NSArray<DEPortModel *> *_outputPorts;
  NSArray<DEPatchPortView *> *_outputPortViews;

  CGFloat _newContentsScale;
  DEPortModel *_layerEnablePort;
  DEPortModel *_layerPreviewPort;
  BOOL _hasTypeOptions;
  NSInteger _portCountBeforeDragging;
  NSString *_currentHeaderText;
  NSString *_currentSubtitleText;
  NSString *_currentTypeNameText;

  NSInteger _portCountBeforeConnection;
  BOOL _allInputPortsConnected;

  BOOL _inputDragHovered;
  DEPatchInfoDrawerView *_infoDrawerView;

  BOOL _dimmed;

  BOOL _connectionDragEnteredFrame;
}

struct DENativePatchColor {
  DEPatchColor color = DEPatchColorProducer;
  BOOL enabled = NO;
};

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];
  _howDirtyAmI = DEPatchViewDirtyFlagAll;
  // disable animations on all layers in patch otherwise layers will animate slower than zoom changes
  _headerBackgroundLayer = [CALayer new];
  [_headerBackgroundLayer de_disableActions];
  _previewLayer = [CALayer new];
  [_previewLayer de_disableActions];
  _previewLayerBorder = [CAGradientLayer new];
  [_previewLayerBorder de_disableActions];

  _headerTextField = [NSTextField new];
  _headerTextField.font = [DEPatchViewLayout defaultTitleFont];
  _headerTextField.textColor = [DEPatchViewLayout defaultTitleTextColor];
  _headerTextField.alignment = [DEPatchViewLayout defaultTitleAlignment];
  _headerTextField.lineBreakMode = [DEPatchViewLayout defaultTitleLineBreakMode];
  _headerTextField.canDrawSubviewsIntoLayer = YES;
  _headerTextField.delegate = self;
  _headerTextField.editable = NO;
  _headerTextField.bordered = NO;

  _subtitleTextField = [NSTextField new];
  _subtitleTextField.font = [DEPatchViewLayout defaultSubtitleFont];
  _subtitleTextField.textColor = [DEPatchViewLayout defaultSubtitleTextColor];
  _subtitleTextField.alignment = [DEPatchViewLayout defaultSubtitleAlignment];
  _subtitleTextField.lineBreakMode = [DEPatchViewLayout defaultSubtitleLineBreakMode];
  _subtitleTextField.canDrawSubviewsIntoLayer = YES;
  _subtitleTextField.editable = NO;
  _subtitleTextField.bordered = NO;

  _portsContainerView = [DEView new];
  _previewLayerIcon = [[DEImageView alloc] initWithFrame:NSZeroRect];

  _typeOptionLayer = [CALayer new];
  [_typeOptionLayer de_disableActions];
  _typeOptionLayer.hidden = YES;
  // This needs to render on top of over layers (i.e. subtitles), so arbitarily bump up the zPosition.
  _typeOptionLayer.zPosition = 10;

  _infoDrawerView = [[DEPatchInfoDrawerView alloc] initWithFrame:CGRectZero];
  [self addSubview:_infoDrawerView];

  _changeNumPortsDragBackgroundLayer = [CALayer new];
  [_changeNumPortsDragBackgroundLayer de_disableActions];
  _changeNumPortsDragBackgroundLayer.backgroundColor =
    deColorOr([DEColor backgroundPatchGraph], [NSColor fbeSolidBackground]).CGColor;
  _changeNumPortsDragBackgroundLayer.cornerRadius = [DEStyle patchChangePortCountDragCornerRadius];
  _changeNumPortsDragBackgroundLayer.hidden = YES;
  _changeNumPortsDragBackgroundLayer.zPosition = 1;

  _changeNumPortsDragLayer = [CALayer new];
  [_changeNumPortsDragLayer de_disableActions];
  _changeNumPortsDragLayer.cornerRadius =
    [DEStyle patchChangePortCountDragCornerRadius] - [DEStyle patchChangePortCountDragBorderWidth];
  _changeNumPortsDragLayer.hidden = YES;

  _hasTypeOptions = NO;

  [self.backgroundLayer addSublayer:_headerBackgroundLayer];
  [self.layer addSublayer:_typeOptionLayer];
  [self.backgroundLayer addSublayer:_previewLayer];
  [_previewLayer addSublayer:_previewLayerBorder];
  [self addSubview:_headerTextField];
  [self addSubview:_subtitleTextField];
  [self addSubview:_portsContainerView];
  [self addSubview:_previewLayerIcon];
  [self.layer addSublayer:_changeNumPortsDragBackgroundLayer];
  [_changeNumPortsDragBackgroundLayer addSublayer:_changeNumPortsDragLayer];
}

#pragma mark - Colors

- (DENativePatchColor)_determinePatchColor:(DEPatchInstance *)patchInstance
{
  DENativePatchColor info {};
  info.enabled = YES;
  info.color = DEPatchColorNormal;

  if ([patchInstance isLoopPatch]) {
    info.color = DEPatchColorLoop;
  } else if ([patchInstance isConsumer]) {
    info.color = DEPatchColorConsumer;
  } else if ([patchInstance isProducer]) {
    info.color = DEPatchColorProducer;
  } else if ([patchInstance isDataPatch]) {
    info.color = DEPatchColorData;
  } else if ([patchInstance isPatchBuilder]) {
    info.color = DEPatchColorPatchBuilder;
  } else {
    info.color = DEPatchColorNormal;
  }

  if (_layerEnablePort) {
    DEValue *enabledValue =
      self.portValuesManager.portValues[@(_layerEnablePort.identifier)] ?: _layerEnablePort.defaultValue;
    info.enabled = enabledValue.boolValue;
  }

  return info;
}

- (void)setInputDragHovered:(BOOL)inputDragHovered
{
  DSetterReturnIfSameValue(_inputDragHovered, inputDragHovered);

  _inputDragHovered = inputDragHovered;

  if (deColorEnabled()) {
    // Do not change the color on hover when using the new colors.
  } else {
    // if the patch is grey, use designated drag colors, otherwise if colored use the patch background and header color
    const BOOL normalColor = [self _determinePatchColor:self.patch].color == DEPatchColorNormal;
    if (_inputDragHovered) {
      _changeNumPortsDragLayer.backgroundColor =
        normalColor ? [NSColor fbeInputDragHoveredColor].CGColor : _headerBackgroundLayer.backgroundColor;
    } else {
      _changeNumPortsDragLayer.backgroundColor =
        normalColor ? [NSColor fbeInputDragColor].CGColor : self.backgroundLayer.backgroundColor;
    }
  }
}

- (void)updateLayer
{
  [super updateLayer];

  const DENativePatchColor patchColorInfo = [self _determinePatchColor:self.patch];
  const auto patchColorSet = patchColors(patchColorInfo.color, patchColorInfo.enabled);
  self.backgroundLayer.borderWidth = 1;
  if (patchColorSet.preview != nil && patchColorSet.previewBorder != nil) {
    _previewLayerBorder.colors = @[ (id)patchColorSet.previewBorder.CGColor, (id)patchColorSet.preview.CGColor ];
  }

  _previewLayerIcon.alphaValue = DEStyle.fbePrimaryAlpha;

  // Set additional background colors based on dimmed state
  self.backgroundLayer.backgroundColor = patchColorSet.background.CGColor;
  self.backgroundLayer.borderColor = deColorOr([NSColor separatorColor], patchColorSet.title).CGColor;
  _headerBackgroundLayer.backgroundColor = patchColorSet.title.CGColor;
  _previewLayer.backgroundColor = patchColorSet.preview.CGColor;

  // for performance, avoid setting background colors of text layers or fields to clear
  // it triggers an expensive function call to _backgroundColorForSmoothing
  // except for experimental header since the stripes won't line up.
  // When dimmed, we have to set these to be transparent so the alpha works correctly otherwise
  // we'd either have to have opaque colors, or work out the right colors so they multiply together
  _headerTextField.backgroundColor = patchColorSet.title;
  _subtitleTextField.backgroundColor = patchColorSet.title;
  _headerTextField.textColor = [DEPatchViewLayout defaultTitleTextColor];
  _subtitleTextField.textColor = [DEPatchViewLayout defaultSubtitleTextColor];

  [self _enumeratePortViews:^(DEPatchPortView *_Nonnull portView, BOOL isInput) {
    portView.patchColor = patchColorInfo.color;
    portView.extendedViewBackgroundColor = patchColorSet.title;
  }];

  if (deColorEnabled()) {
    _changeNumPortsDragLayer.backgroundColor = patchColorSet.portCountHandleColor.CGColor;
    _changeNumPortsDragBackgroundLayer.backgroundColor = [DEColor backgroundPatchGraph].CGColor;
    _changeNumPortsDragLayer.backgroundColor = patchColorSet.portCountHandleColor.CGColor;
  }
}

#pragma mark - Layout

- (void)updateShadow
{
  if (deColorEnabled()) {
    self.layer.shadowPath = nil;
  } else {
    CGPathRef shadowPath =
      CGPathCreateWithRoundedRect(self.bounds, [DEStyle patchCornerRadius], [DEStyle patchCornerRadius], nil);
    self.layer.shadowPath = shadowPath;
    CGPathRelease(shadowPath);
  }
}

- (NSArray<DEPatchPortView *> *)recreatePorts:(NSArray<DEPatchPortView *> *)portViews
                                      isInput:(BOOL)isInput
                                 visiblePorts:(NSArray<DEPortModel *> *)visiblePorts
                                  patchLayout:(DEDefaultPatchViewLayout *)patchLayout
{
  // We want to reuse any port views that already exist for the desired port at that
  // position. If we do not do this, when we add an extra port when dragging a connection
  // on an input port on a patch, the connection will break because the view that started
  // the gesture will be released.

  // Find the index of the first existing port view that does not have the same
  // port that should be on that port, if any. Advances visiblePortIndex to indicate
  // the first port that must be rebuilt.
  NSUInteger portIdx = 0;
  if (portViews.count) {
    for (; portIdx < visiblePorts.count && portIdx < portViews.count; portIdx++) {
      DEPortModel *desiredPort = visiblePorts[portIdx];
      DEPortModel *existingPort = portViews[portIdx].port;
      if (![desiredPort isEqual:existingPort]) {
        // The view isn't for the port at this index, so we will have
        // to rebuild everything from this point onwards.
        break;
      }
    }
  }

  // Create a mutable copy to build up the new port views.
  NSMutableArray<DEPatchPortView *> *updatedPortViews = [(portViews ?: @[]) mutableCopy];

  // If we have existing views that should no longer be used, remove them now.
  if (updatedPortViews.count > portIdx) {
    // Have all the port views we will remove remove themselves from the superview.
    for (NSUInteger portViewIdx = portIdx; portViewIdx < updatedPortViews.count; portViewIdx++) {
      [updatedPortViews[portViewIdx] removeFromSuperview];
    }
    // Remove the extra port views.
    [updatedPortViews removeObjectsInRange:NSMakeRange(portIdx, updatedPortViews.count - portIdx)];
  }

  // Add all the needed port views now, if any.
  const DENativePatchColor patchColorInfo = [self _determinePatchColor:self.patch];
  const auto patchColorSet = patchColors(patchColorInfo.color, patchColorInfo.enabled);

  for (; portIdx < visiblePorts.count; portIdx++) {
    DEPortModel *port = visiblePorts[portIdx];
    DEComponentIndexPath *path = [DEComponentIndexPath responder:DEEditorResponderPatchEditor
                                                           patch:self.patchID
                                                            port:port.identifier
                                                         isInput:isInput];

    DEPatchPortView *portView = [[DEPatchPortView alloc] initWithPort:port
                                                               layout:[patchLayout portLayoutForModel:port]
                                                   currentContainerID:self.currentContainer.identifier
                                                      modelController:self.modelController
                                                                 path:path
                                                      resourceManager:self.resourceManager
                                                       valueFormatter:self.valueFormatter
                                                           patchColor:patchColorInfo.color
                                          extendedViewBackgroundColor:patchColorSet.title];

    [_portsContainerView addSubview:portView];
    portView.portViewDelegate = self;

    [updatedPortViews addObject:portView];
  }

  return [updatedPortViews copy];
}

- (void)recreatePortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  [self recreateInputPortsIfNecessary:patchLayout];
  [self recreateOutputPortsIfNecessary:patchLayout];
}

- (void)recreateInputPortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // If input ports have changed, remove and recreate _inputPortViews. Otherwise, update port values
  if (_howDirtyAmI & DEPatchViewDirtyFlagPortViews) {
    NSArray<DEPortModel *> *inputs =
      DEPreferences.showHiddenPatchesAndPorts ? self.patch.inputs : self.patch.visibleInputs;
    if (![_inputPorts isEqualToArray:inputs]) {
      _inputPortViews = [self recreatePorts:_inputPortViews isInput:YES visiblePorts:inputs patchLayout:patchLayout];
      _inputPorts = inputs;
      _howDirtyAmI |= DEPatchViewDirtyFlagTitleAndPortsLayout;
    }
  }
}

- (void)recreateOutputPortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // If output ports have changed, remove and recreate _outputPortViews. Otherwise, update port values
  if (_howDirtyAmI & DEPatchViewDirtyFlagPortViews) {
    NSArray<DEPortModel *> *outputs =
      DEPreferences.showHiddenPatchesAndPorts ? self.patch.outputs : self.patch.visibleOutputs;
    if (![_outputPorts isEqualToArray:outputs]) {
      _outputPortViews = [self recreatePorts:_outputPortViews isInput:NO visiblePorts:outputs patchLayout:patchLayout];
      _outputPorts = outputs;
      _howDirtyAmI |= DEPatchViewDirtyFlagTitleAndPortsLayout;
    }
  }
}

- (void)setPortViewLayouts:(DEDefaultPatchViewLayout *)patchLayout
{
  for (NSUInteger i = 0; i < _inputPortViews.count; ++i) {
    DEPortViewLayout *layout = patchLayout.inputPortLayouts[i];
    _inputPortViews[i].portViewLayout = layout;
  }
  for (NSUInteger i = 0; i < _outputPortViews.count; ++i) {
    DEPortViewLayout *layout = patchLayout.outputPortLayouts[i];
    _outputPortViews[i].portViewLayout = layout;
  }
}

- (void)remeasureTitleAndBackground:(DEDefaultPatchViewLayout *)patchLayout
{
  self.frame = patchLayout.frame;
  self.backgroundLayer.frame = patchLayout.backgroundLayer;
  self.previewLayer.frame = patchLayout.previewLayerFrame;
  self.previewLayerIcon.frame = patchLayout.previewLayerFrame;
  self.previewLayerBorder.transform = patchLayout.previewBorderTransform;
  self.previewLayerBorder.frame = patchLayout.previewLayerBorderFrame;
  self.headerBackgroundLayer.frame = patchLayout.titleBackgroundViewFrame;
  _portsContainerView.frame = patchLayout.portContainerViewFrame;
  [self updateShadow];

  _headerTextField.frame = patchLayout.titleViewFrame;
  _subtitleTextField.frame = patchLayout.subtitleViewFrame;

  NSString *title = patchLayout.title;
  NSString *subtitle = patchLayout.subtitle;
  // If a typeName is specified, then overwrite the subtitle, if shown, with it
  // or the header if no subtitle shown. Note that we do not size based on this,
  // but will have sized based on the actual header/subtitle.
  if (NSString *typeName = patchLayout.typeName) {
    if (subtitle.length) {
      subtitle = typeName;
    } else {
      title = typeName;
    }
  }

  if (title != nil && ![_headerTextField.stringValue isEqualToString:title]) {
    _headerTextField.stringValue = title;
  }
  if (subtitle != nil && ![_subtitleTextField.stringValue isEqualToString:subtitle]) {
    _subtitleTextField.stringValue = subtitle;
  }

  _typeOptionLayer.frame = _hasTypeOptions ? patchLayout.typeOptionFrame : CGRectZero;
  _typeOptionRect = patchLayout.typeOptionRect;

  _changeNumPortsDragBackgroundLayer.frame =
    self.hasPortCountVariance ? patchLayout.variablePortDragBackgroundFrame : CGRectZero;
  _changeNumPortsDragLayer.frame = self.hasPortCountVariance ? patchLayout.variablePortDragFrame : CGRectZero;
}

- (void)changeHeaderAndSetDirty:(NSString *)text patchLayout:(DEDefaultPatchViewLayout *)patchLayout
{
  if (![text isEqualToString:_currentHeaderText]) {
    _currentHeaderText = text;

    if (patchLayout.debugText) {
      text = [_currentHeaderText stringByAppendingFormat:@" %@", patchLayout.debugText];
    }
    [self.delegate updatePatchLayout:[patchLayout layoutWithTitle:text]];
    _howDirtyAmI |= DEPatchViewDirtyFlagTitleAndPortsLayout;
    [self setNeedsReconfiguration];
  }
}

- (void)changeSubtitleAndSetDirty:(NSString *)text patchLayout:(DEDefaultPatchViewLayout *)patchLayout
{
  if (![text isEqualToString:_currentSubtitleText]) {
    _currentSubtitleText = text;
    [self.delegate updatePatchLayout:[patchLayout layoutWithSubtitle:text]];
    _subtitleTextField.stringValue = patchLayout.subtitle;
    _howDirtyAmI |= DEPatchViewDirtyFlagTitleAndPortsLayout;
  }
}

- (void)updateTitleAndSubtitleIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // layer patches can never edit title
  if (([self.patch isLayerOutput] || [self.patch isLayerBindingOrCombiner]) && _layerPatchInstance) {
    [self changeHeaderAndSetDirty:_layerPatchInstance.name patchLayout:patchLayout];
  } else if (!self.isEditingTitle) {
    [self changeHeaderAndSetDirty:self.patch.name patchLayout:patchLayout];
    if (patchLayout.subtitle.length) {
      [self changeSubtitleAndSetDirty:patchLayout.prototypeName patchLayout:patchLayout];
    }
  }
}

- (void)updateShouldShowTypeName:(BOOL)shouldShowTypeName
{
  NSString *typeName = nil;
  if (shouldShowTypeName) {
    typeName = NSStringFromDEValueType(self.patch.typeVariant, self.patch.subtypeVariant);
  }

  if (typeName != _currentTypeNameText && ![typeName isEqualToString:_currentTypeNameText]) {
    _currentTypeNameText = typeName;

    if (auto *const patchLayout =
          DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DEDefaultPatchViewLayout)) {
      [self.delegate updatePatchLayout:[patchLayout layoutWithTypeName:typeName]];
    }

    _howDirtyAmI |= DEPatchViewDirtyFlagTitleAndPortsLayout;
    [self setNeedsReconfiguration];
  }
}

- (void)changeHeaderEditableIfNecessary
{
  bool editingTitle = [self.focus editingPatchTitle:self.patchID] && self.focus.context == nil;
  if (_headerTextField.isEditable != editingTitle) {
    _headerTextField.editable = editingTitle;
    if (editingTitle) {
      [self.window makeFirstResponder:_headerTextField];
    }
  }
}

- (void)_updateEnableState:(DEPatchInstance *)layerPatchInstance
{
  if (_layerEnablePort) { // this is tied to the previous layer whose port we are observing
    [self.portValuesManager removeObserver:self forPort:_layerEnablePort.identifier];
  }
  _layerPatchInstance = layerPatchInstance;
  if (layerPatchInstance) {
    _layerEnablePort = [_layerPatchInstance findInputPortWithTag:DELayerPortTag::Enable];
    [self.portValuesManager addObserver:self forPort:_layerEnablePort.identifier];
  } else {
    _layerEnablePort = nil;
  }
}

- (void)_updateLayerPatchModelForProducers
{
  DEPatchInstance *layerPatchInstance;
  DEPortModel *layerPreviewPort = [self.patch firstInputPortOfTypeLayer];
  if (layerPreviewPort != _layerPreviewPort) {
    if (_layerPreviewPort) {
      [self.portValuesManager removeObserver:self forPort:_layerPreviewPort.identifier];
    }
    if (layerPreviewPort) {
      [self.portValuesManager addObserver:self forPort:layerPreviewPort.identifier];
    }
    _layerPreviewPort = layerPreviewPort;
  }
  if (_layerPreviewPort) {
    DEValue *layerPortValue = [self.portValuesManager readValueForPort:_layerPreviewPort ofPatch:self.patch];
    if (layerPortValue) {
      layerPatchInstance = [self.currentContainer findPatchWithIdentifier:layerPortValue.identifierLegacyValue];
    }
  }
  if (layerPatchInstance != _layerPatchInstance) {
    [self _updateEnableState:layerPatchInstance];
    [self updateLayerPreview];
  }
}

- (void)updateLayerPatchModel:(DEDefaultPatchViewLayout *)patchLayout
{
  if (self.patch.editorData.layerId) {
    DEPatchInstance *layerPatchInstance = [self.currentContainer findPatchWithIdentifier:self.patch.editorData.layerId];
    if (layerPatchInstance != _layerPatchInstance) {
      [self _updateEnableState:layerPatchInstance];
      [self updateLayerPreview];
      [self updateTitleAndSubtitleIfNecessary:patchLayout];
    }
  } else if (((_howDirtyAmI & DEPatchViewDirtyFlagLayerPorts) == DEPatchViewDirtyFlagLayerPorts) &&
             [self.patch isProducer]) {
    [self _updateLayerPatchModelForProducers];
  }
}

- (void)updateLayerPreview
{
  if (_layerPatchInstance) {
    NSImage *icon = [NSImage de_imageForPatchInstance:_layerPatchInstance
                                         systemLookup:nil
                                            inContext:DEPreviewContextPatch
                                                scale:self.de_backingScaleFactor];
    _previewLayerIcon.image = icon;
  } else {
    _previewLayerIcon.image = nil;
  }
}

// called when zoom or window changes
- (void)setContentsScale:(CGFloat)contentsScale
{
  DSetterReturnIfSameValue(contentsScale, _newContentsScale);
  _newContentsScale = contentsScale;
  [self updateAllViewContentsScale];
}

// called when isOffScreen changes
- (void)setIsOffscreen:(BOOL)isOffscreen
{
  [super setIsOffscreen:isOffscreen];
  DSetterReturnIfSameValue(isOffscreen, self.hidden);

  [self updateAllViewContentsScale];
}

// ex: necessary for when a patch becomes visible, like during a scroll or pan, must update the contentsScale of all views
- (void)updateAllViewContentsScale
{
  if (diamond::math::FloatsEqual(self.contentsScale, _newContentsScale)) {
    // Already updated. Nothing to do
    return;
  }

  if (!self.isOffscreen) {
    [super setContentsScale:_newContentsScale];

    if (_hasTypeOptions) {
      [_typeOptionLayer setContents:[_typeOptionArrowsImage layerContentsForContentsScale:_newContentsScale]];
      _typeOptionLayer.contentsScale = _newContentsScale;
    }
  }
}

#pragma mark - Lifecycle

- (void)mountPatch:(DEPatchInstance *)patch
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, patch);

  DEPatchInstance *oldModel = self.patch;
  [super mountPatch:patch];

  if ((patch.inputs != oldModel.inputs) || (patch.outputs != oldModel.outputs)) {
    _howDirtyAmI |= DEPatchViewDirtyFlagPortViews;
  }

  _howDirtyAmI |= DEPatchViewDirtyFlagLayerPorts;

  [self setupTypeOptionLayer];
  [self updateDimmed];
  [self updatePatchColors];
  [self updateAllViewContentsScale];
}

- (void)setupTypeOptionLayer
{
  if (self.delegate && self.patch) {
    if ([self.delegate hasTypeMenuForNativePath:self.patchID]) {
      _hasTypeOptions = YES;
      _typeOptionArrowsImage = [self.class bundleImageNamed:@"Arrows"];
      [_typeOptionLayer setContentsGravity:kCAGravityCenter];
      [_typeOptionLayer setContents:[_typeOptionArrowsImage layerContentsForContentsScale:self.contentsScale]];
      [_typeOptionLayer setContentsScale:self.contentsScale];
    }
  }
}

- (void)reconfigure
{
  auto *const patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DEDefaultPatchViewLayout);
  if (!patchLayout) {
    DEReportMustFix(@"Patch layout is nil and shouldn't be.");
    return;
  }

  [self updateLayerPatchModel:patchLayout];
  [self recreatePortsIfNecessary:patchLayout];
  [self remeasureTitleAndBackground:patchLayout];
  [self setPortViewLayouts:patchLayout];
  [self changeHeaderEditableIfNecessary];
  [self updateTargets];
  [self updateInfoDrawer:patchLayout];

  _howDirtyAmI = DEPatchViewDirtyFlagClean;

  [super reconfigure];
}

- (void)dealloc
{
  [self.portValuesManager removeObserver:self];
}

- (void)updateTargets
{
  [self updateDimmed];
  [self updatePatchColors];

  const auto selectedPort = self.focus.selectedPort;
  const auto targetIsPortDot =
    (self.focus.target == DEEditorFocusTargetInputPortDot || self.focus.target == DEEditorFocusTargetOutputPortDot);

  const DEIdentifier editingPortID =
    (self.focus.target == DEEditorFocusTargetInputPortValue && self.focus.responder == DEEditorResponderPatchEditor)
    ? self.focus.selectedPort
    : DEIdentifierInvalid;

  [self _enumeratePortViews:^(DEPatchPortView *_Nonnull portView, BOOL isInput) {
    const DEIdentifier portID = portView.port.identifier;

    portView.isPortSelected = targetIsPortDot && portID == selectedPort;
    portView.isPortConnected = [self.connectedPorts containsObject:@(portID)];
    portView.isPortLooped = [self.loopedPorts containsObject:@(portID)];

    const BOOL editing = portID == editingPortID;
    NSUInteger editingSubport = editing ? self.focus.selectedPortComponent : NSNotFound;
    [portView setIsEditing:editing withSubport:editingSubport];
  }];
}

- (void)setFocus:(DEEditorFocus *)focus
{
  DEEditorFocus *oldFocus = self.focus;
  [super setFocus:focus];

  // If the focus was not anything on our patch before or now, it doesn't affect us.
  if (oldFocus.selectedPatch != self.patchID && focus.selectedPatch != self.patchID) {
    return;
  }

  // If the port changed, or the subport component changed, we need to update the targets (i.e. focusing a subport).
  if (oldFocus.selectedPort != focus.selectedPort || oldFocus.selectedPortComponent != focus.selectedPortComponent ||
      oldFocus.target != focus.target) {
    [self updateTargets];
  }
}

- (void)setConnectedPorts:(NSSet<NSNumber *> *)connectedPorts
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.connectedPorts,
                                                                                        connectedPorts);
  [super setConnectedPorts:connectedPorts];
  _howDirtyAmI |= DEPatchViewDirtyFlagPortViews;
}

- (void)setLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.loopedPorts, loopedPorts);
  [super setLoopedPorts:loopedPorts];
  _howDirtyAmI |= DEPatchViewDirtyFlagPortViews;
}

#pragma mark - Info Drawer

- (void)updateInfoDrawer:(DEDefaultPatchViewLayout *)patchLayout
{
  if (self.showInfoDrawer) {
    _infoDrawerView.frame = (CGRect) {
      .origin =
        (CGPoint) {
          .x = 0,
          // Drawer overlaps with the bottom of the patch.
          .y = patchLayout.frame.size.height - 5.,
        },
      .size =
        (CGSize) {
          .width = patchLayout.frame.size.width,
          .height = kDEPatchInfoDrawerViewHeight,
        },
    };
  }
}

- (void)updateInfoDrawerVisibility
{
  BOOL wasVisible = _infoDrawerView.frame.size.height > 0;

  [_infoDrawerView enableLoopCountView:DEPreferences.showPatchLoopCounts];
  [_infoDrawerView enablePerformanceBar:DEPreferences.showPatchPerformance];

  // Update info drawer's frame when preference is on and it wasn't previously visible
  auto *const patchLayout = DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DEDefaultPatchViewLayout);
  if (!wasVisible && (DEPreferences.showPatchLoopCounts || DEPreferences.showPatchPerformance)) {
    [self updateInfoDrawer:patchLayout];
  }
}

- (BOOL)showInfoDrawer
{
  return DEPreferences.showPatchLoopCounts || DEPreferences.showPatchPerformance;
}

#pragma mark - Gestures

- (void)mouseDownOnPatch:(DESimpleMouseDownGestureRecognizer *)recognizer
{
  // Process if this is a click on a type menu and avoid any other handlers if so.
  const CGPoint clickPoint = [recognizer locationInView:self];
  if (_hasTypeOptions) {
    if (CGRectContainsPoint(_typeOptionRect, clickPoint)) {
      // Show type menu when recognized so that we do not interrupt the gesture on began.
      // Note: This recognizer fires a Recognized, but could be fixed to fire an Ended,
      // so checking for both here.
      if (recognizer.state == NSGestureRecognizerStateRecognized || recognizer.state == NSGestureRecognizerStateEnded) {
        NSMenu *typeMenu = [self.delegate contextMenuForNativePatch:self.patchID];
        [typeMenu de_popUpMenuPositioningItem:nil
                                   atLocation:[recognizer locationInView:recognizer.view]
                                       inView:recognizer.view];
      }
      return; // Prevent all other behaviors when clicking in type menu
    }
  } else if (_previewLayerIcon.image && CGRectContainsPoint([_previewLayer frame], clickPoint) &&
             !NSApp.currentEvent.shiftIsDown) {
    if (recognizer.state == NSGestureRecognizerStateRecognized || recognizer.state == NSGestureRecognizerStateEnded) {
      [self.delegate patchLayerPreviewSingleClicked:_layerPatchInstance.identifier];
    }
    return;
  }

  [super mouseDownOnPatch:recognizer];
}

- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer
{
  const CGPoint clickPoint = [recognizer locationInView:self];
  if (CGRectContainsPoint([_headerTextField frame], clickPoint)) {
    [self.delegate patchTitleBeganEditing:self.patchID];
  } else {
    [super doubleClick:recognizer];
  }
}

- (NSView *)hitTest:(NSPoint)point
{
  if (_changeNumPortsDragBackgroundLayer) {
    // The _changeNumPortsDragBackgroundLayer is slightly outside of our bounds, but we'd like it be clickable anyway (for dragging to change number of inputs)
    CGPoint pointInOurBounds = point - self.frame.origin;
    if (CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, pointInOurBounds)) {
      return self;
    }
  }
  return [super hitTest:point];
}

- (void)dragOnPatch:(DEPanGestureRecognizer *)recognizer
{
  switch (recognizer.state) {
    case NSGestureRecognizerStateBegan: {
      const CGPoint dragPoint = [recognizer locationInView:self];
      const CGPoint translation = [recognizer translationInView:self];
      const CGPoint adjustedDragPoint = dragPoint - translation;

      BOOL isDraggingPortCount = CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, adjustedDragPoint);
      self.dragMode = isDraggingPortCount ? DEPatchViewDragModePortCount : DEPatchViewDragModePatch;
      if (self.isDraggingPortCount) {
        _portCountBeforeDragging = self.variablePortCount;
        [self.delegate patchPortCountBeganChanging:self.patchID];
      } else if (self.isDraggingPatch) {
        [self.delegate draggedPatch:recognizer patch:self.patchID];
      }
      break;
    }

    case NSGestureRecognizerStateChanged: {
      if (self.isDraggingPortCount) {
        const auto distance = [recognizer translationInView:self];
        NSInteger deltaNumberOfRows = floorf(distance.y / (2 * deGrid));

        const NSInteger desiredNumberOfPorts =
          [self.modelController.editor allowedPortCountChangeOnPatch:self.patch
                                                   desiredPortChange:_portCountBeforeDragging + deltaNumberOfRows];

        [self.delegate updatePatchEditingPortCountFieldInWindow:[self convertPoint:[recognizer locationInView:self]
                                                                            toView:nil]
                                                shouldShowCount:YES
                                                           text:self.portCountTooltipText];
        if (desiredNumberOfPorts != self.variablePortCount) {
          if (self.portCountVariance == DEPatchViewPortVarianceInputs) {
            [self.delegate contextMenuChangeNumberOfInputs:desiredNumberOfPorts forPatch:self.patch];
          } else if (self.portCountVariance == DEPatchViewPortVarianceOutputs) {
            [self.delegate contextMenuChangeNumberOfOutputs:desiredNumberOfPorts forPatch:self.patch];
          }
        }
      } else if (self.isDraggingPatch) {
        [self.delegate draggedPatch:recognizer patch:self.patchID];
      }
      break;
    }

    // We just end the same for cancelled and failure for now and people can undo.
    case NSGestureRecognizerStateEnded:
    case NSGestureRecognizerStateCancelled:
    case NSGestureRecognizerStateFailed: {
      if (self.isDraggingPortCount) {
        const auto mouseLocation = [recognizer locationInView:self];
        [self updateShouldShowInputDragView:mouseLocation
                           locationInWindow:[recognizer locationInView:nil]
                        isDraggingPortCount:NO]; // About to stop dragging
        [self updateShouldShowTypeOptionLayerForMouseLocation:mouseLocation];
        [self updateShouldShowTypeNameForMouseLocation:mouseLocation];
        [self updateInfoDrawerView:mouseLocation];
        [self.delegate patchPortCountEndedChanging:self.patchID];
      } else if (self.isDraggingPatch) {
        [self.delegate draggedPatch:recognizer patch:self.patchID];
      }
      self.dragMode = DEPatchViewDragModeNone;
      break;
    }

    case NSGestureRecognizerStatePossible:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(NSGestureRecognizerState, recognizer.state);
      break;
  }
}

- (CGRect)boundsForTrackingArea
{
  return CGRectUnion(CGRectUnion([super boundsForTrackingArea], _changeNumPortsDragBackgroundLayer.frame),
                     _changeNumPortsDragLayer.frame);
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  const auto mouseLocationInWindow = [event locationInWindow];
  const auto mouseLocation = [self convertPoint:mouseLocationInWindow fromView:nil];
  [self updateShouldShowTypeOptionLayerForMouseLocation:mouseLocation];
  [self updateShouldShowTypeNameForMouseLocation:mouseLocation];
  [self updatePortViewsMouseEvents:event];
  [self updateShouldShowInputDragView:mouseLocation
                     locationInWindow:mouseLocationInWindow
                  isDraggingPortCount:self.isDraggingPortCount];
  [self updateHoverOverLayerPreview:mouseLocation];
  [self updateInfoDrawerView:mouseLocation];
}

- (void)mouseMoved:(NSEvent *)event
{
  [super mouseMoved:event];
  const auto mouseLocationInWindow = [event locationInWindow];
  const auto mouseLocation = [self convertPoint:mouseLocationInWindow fromView:nil];
  [self updateShouldShowTypeOptionLayerForMouseLocation:mouseLocation];
  [self updateShouldShowTypeNameForMouseLocation:mouseLocation];
  [self updatePortViewsMouseEvents:event];
  [self updateShouldShowInputDragView:mouseLocation
                     locationInWindow:mouseLocationInWindow
                  isDraggingPortCount:self.isDraggingPortCount];
  [self updateInfoDrawerView:mouseLocation];
  [self updateHoverOverLayerPreview:mouseLocation];
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  const auto mouseLocationInWindow = [event locationInWindow];
  const auto mouseLocation = [self convertPoint:mouseLocationInWindow fromView:nil];
  [self updateShouldShowTypeOptionLayer:NO];
  [self updateShouldShowTypeName:NO];
  [self updatePortViewsMouseEvents:event];
  [self updateShouldShowInputDragView:mouseLocation
                     locationInWindow:mouseLocationInWindow
                  isDraggingPortCount:self.isDraggingPortCount];
  [self updateHoverOverLayerPreview:mouseLocation];
  [self updateInfoDrawerView:mouseLocation];
}

- (void)connectionDragEnteredFrame
{
  _connectionDragEnteredFrame = YES;
  // Make sure to update any hover states for ports.
  [self updatePortViewsMouseEvents:[NSApp currentEvent]];

  _portCountBeforeConnection = self.variablePortCount;

  BOOL allInputPortsConnected = YES;
  for (DEPatchPortView *portView in _inputPortViews) {
    if (!portView.isPortConnected) {
      allInputPortsConnected = NO;
      break;
    }
  }
  _allInputPortsConnected = allInputPortsConnected;
}

- (void)connectionDragEventAtPoint:(CGPoint)point
{
  // Make sure to update any hover states for ports.
  [self updatePortViewsMouseEvents:[NSApp currentEvent]];

  if (self.portCountVariance == DEPatchViewPortVarianceInputs && _allInputPortsConnected) {
    BOOL didAddTemporaryPort = self.variablePortCount == _portCountBeforeConnection + 1;
    CGPoint pointInPortContainer = point - _portsContainerView.frame.origin;
    if (didAddTemporaryPort && _inputPortViews.count < 2) {
      DEReportMustFix(@"Temporary port was added, but there is only %lu input port(s). There should be at least 2.",
                      _inputPortViews.count);
      return;
    }
    CGRect extraPortHitBox = didAddTemporaryPort
      ? CGRectUnion(_inputPortViews[_inputPortViews.count - 2].frame, _inputPortViews[_inputPortViews.count - 1].frame)
      : _inputPortViews.lastObject.frame;
    if (CGRectContainsPoint(extraPortHitBox, pointInPortContainer)) {
      // only add one port view during a drag operation
      if (!didAddTemporaryPort && self.variablePortCount < self.patch.editorData.inputCountMax) {
        [self.delegate contextMenuChangeNumberOfInputs:self.variablePortCount + 1 forPatch:self.patch];
      }
    } else if (didAddTemporaryPort && self.variablePortCount > self.patch.editorData.inputCountMin) {
      [self.delegate contextMenuChangeNumberOfInputs:self.variablePortCount - 1 forPatch:self.patch];
    }
  }
}

- (void)connectionDragExitedFrame
{
  // Make sure to update any hover states for ports. Do not send event as it
  // may be on the border of what the patch considers a hover.
  [self updatePortViewsMouseEvents:nil];
  _connectionDragEnteredFrame = NO;

  BOOL didAddTemporaryPort = self.variablePortCount == _portCountBeforeConnection + 1;
  if (didAddTemporaryPort && self.variablePortCount > self.patch.editorData.inputCountMin) {
    [self.delegate contextMenuChangeNumberOfInputs:self.variablePortCount - 1 forPatch:self.patch];
  }
}

- (void)connectionCompletedForTarget:(DEConnectionDraggingTarget *)target
{
  DEPortModel *lastPort =
    DEPreferences.showHiddenPatchesAndPorts ? self.patch.inputs.lastObject : self.patch.visibleInputs.lastObject;

  const BOOL didAddTemporaryPort = self.variablePortCount == _portCountBeforeConnection + 1;
  const BOOL didConnectTemporaryPort = lastPort.identifier == target.singleSelectionPort;
  const BOOL shouldRemoveTemporaryPort = didAddTemporaryPort && !didConnectTemporaryPort;
  if (shouldRemoveTemporaryPort && self.variablePortCount > self.patch.editorData.inputCountMin) {
    [self.delegate contextMenuChangeNumberOfInputs:self.variablePortCount - 1 forPatch:self.patch];
  }
}

- (BOOL)isDraggingPortCount
{
  return self.dragMode == DEPatchViewDragModePortCount;
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)fieldEditor doCommandBySelector:(SEL)commandSelector
{
  if ((commandSelector == @selector(insertNewline:)) || (commandSelector == @selector(cancelOperation:))) {
    [fieldEditor.window makeFirstResponder:nil];
    // Note that this is used to update the title in the case of changing the name of a global broadcaster.  If a user chooses to cancel that operation, we want to re-update the title so the old name appears again.  For other cases, this operation will not change anything.
    if ([self.patch isGlobalWirelessBroadcaster]) {
      auto *const patchLayout =
        DESafeCastToClass([self.delegate patchLayoutByID:self.patchID], DEDefaultPatchViewLayout);
      [self updateTitleAndSubtitleIfNecessary:patchLayout];
    }
    return YES;
  }
  return NO;
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSString *text = [_headerTextField stringValue];
  [_headerTextField resignFirstResponder];
  [self.delegate patchTitleEndedEditing:self.patchID withText:text];
}

- (void)updateShouldShowTypeOptionLayerForMouseLocation:(NSPoint)mouseLocation
{
  // show the type arrows when mouse hovers over the patch itself or when the mouse is over the
  // _changeNumPortsDragBackgroundLayer. Do not show type arrows before patch is inserted.
  const BOOL shouldShow = (!self.isStillBeingInserted &&
                           (CGRectContainsPoint(self.backgroundLayer.frame, mouseLocation) ||
                            CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, mouseLocation))) &&
    [self.delegate canEditCurrentContainer];
  [self updateShouldShowTypeOptionLayer:shouldShow];
}

- (void)updateShouldShowTypeOptionLayer:(BOOL)shouldShow
{
  _typeOptionLayer.hidden = !shouldShow;
}

- (void)updateShouldShowTypeNameForMouseLocation:(NSPoint)mouseLocation
{
  // Show type name if there are types, we are not editing title, and mouse is over type menu.
  const BOOL shouldShowTypeName =
    _hasTypeOptions && !self.isEditingTitle && CGRectContainsPoint(_typeOptionRect, mouseLocation);
  [self updateShouldShowTypeName:shouldShowTypeName];
}

- (void)updateShouldShowInputDragView:(NSPoint)mouseLocation
                     locationInWindow:(NSPoint)locationInWindow
                  isDraggingPortCount:(BOOL)isDraggingPortCount
{
  if (isDraggingPortCount) {
    _changeNumPortsDragBackgroundLayer.hidden = NO;
    _changeNumPortsDragLayer.hidden = NO;
    [self setInputDragHovered:YES];
  } else if (!self.isStillBeingInserted) {
    // show the drag view when mouse hovers over the patch itself or when the mouse is over the
    // _changeNumPortsDragBackgroundLayer. Do not show drag view before patch is inserted.
    const BOOL hidden = (!self.hasPortCountVariance ||
                         !(CGRectContainsPoint(self.backgroundLayer.frame, mouseLocation) ||
                           CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, mouseLocation)) ||
                         self.isStillBeingInserted);
    _changeNumPortsDragBackgroundLayer.hidden = hidden;
    _changeNumPortsDragLayer.hidden = hidden;

    const BOOL hoveredOverInputDragLayer = CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, mouseLocation);
    [self setInputDragHovered:hoveredOverInputDragLayer];

    // display the number of inputs we currently have
    [self.delegate updatePatchEditingPortCountFieldInWindow:locationInWindow
                                            shouldShowCount:hoveredOverInputDragLayer
                                                       text:self.portCountTooltipText];
  }
}

- (void)updateHoverOverLayerPreview:(NSPoint)mouseLocation
{
  const BOOL isHovering = CGRectContainsPoint(_previewLayer.frame, mouseLocation);
  if (_previewLayerIcon.image) {
    if (isHovering && !NSApp.currentEvent.shiftIsDown) {
      _previewLayerIcon.image = [NSImage imageWithSystemSymbolName:@"scope" accessibilityDescription:@"scope"];
      _previewLayerIcon.contentTintColor = [NSColor whiteColor];
      _previewLayerIcon.toolTip = NSLocalizedString(@"Go to layer", nil);
    } else {
      _previewLayerIcon.image = [NSImage de_imageForPatchInstance:_layerPatchInstance
                                                     systemLookup:nil
                                                        inContext:DEPreviewContextPatch
                                                            scale:self.de_backingScaleFactor];
      _previewLayerIcon.contentTintColor = nil;
      _previewLayerIcon.toolTip = nil;
    }
  }
}

- (void)updateInfoDrawerView:(NSPoint)mouseLocation
{
  // Show if not over the patch or drag handle
  const BOOL shouldShow = !CGRectContainsPoint(self.backgroundLayer.frame, mouseLocation) &&
    !CGRectContainsPoint(_changeNumPortsDragBackgroundLayer.frame, mouseLocation);

  _infoDrawerView.animator.alphaValue = shouldShow ? 1. : 0.;
}

#pragma mark - Ports

- (void)_enumeratePortViews:(void (^_Nonnull)(DEPatchPortView *_Nonnull portView, BOOL isInput))block
{
  for (DEPatchPortView *inputPortView in _inputPortViews) {
    block(inputPortView, YES);
  }
  for (DEPatchPortView *outputPortView in _outputPortViews) {
    block(outputPortView, NO);
  }
}

- (void)updatePortViewsMouseEvents:(nullable NSEvent *)event
{
  const BOOL isTopPatch = event != nil && [self.delegate isTopPatchForHoverEvents:self atPoint:event.locationInWindow];
  [self _enumeratePortViews:^(DEPatchPortView *_Nonnull portView, BOOL isInput) {
    [portView updateHoveredForPortViewEvent:event
                                 isTopPatch:isTopPatch
                       isDraggingConnection:self->_connectionDragEnteredFrame];
  }];
}

- (DEPatchViewPortVariance)portCountVariance
{
  if (self.patch.hasInputCountVariance) {
    return DEPatchViewPortVarianceInputs;
  } else if (self.patch.hasOutputCountVariance) {
    return DEPatchViewPortVarianceOutputs;
  } else {
    return DEPatchViewPortVarianceNone;
  }
}

- (NSUInteger)variablePortCount
{
  if (self.portCountVariance == DEPatchViewPortVarianceInputs) {
    return self.patch.inputCountVariant;
  } else if (self.portCountVariance == DEPatchViewPortVarianceOutputs) {
    return self.patch.outputCountVariant;
  } else {
    return 0;
  }
}

- (nullable NSAttributedString *)portCountTooltipText
{
  NSString *portStr = [NSString stringWithFormat:@"%lu", self.variablePortCount];
  NSString *text;
  if (self.portCountVariance == DEPatchViewPortVarianceInputs) {
    text = [NSString stringWithFormat:NSLocalizedString(@"Inputs: %@", nil), portStr];
  } else if (self.portCountVariance == DEPatchViewPortVarianceOutputs) {
    text = [NSString stringWithFormat:NSLocalizedString(@"Outputs: %@", nil), portStr];
  }
  if (!text) {
    return nil;
  }
  NSRange rangeOfPortCount = [text rangeOfString:portStr];
  NSMutableAttributedString *attrText = [[NSMutableAttributedString alloc] initWithString:text];
  [attrText addAttribute:NSFontAttributeName value:[NSFont fbeBoldRegularSystemControlFont] range:rangeOfPortCount];
  return attrText;
}

- (BOOL)hasPortCountVariance
{
  return self.portCountVariance != DEPatchViewPortVarianceNone;
}

- (nullable DEComponentIndexPath *)nextEditingPortInForwardDirection:(BOOL)isForward
{
  NSMutableArray<DEComponentIndexPath *> *selectablePorts = [NSMutableArray array];
  for (DEPatchPortView *inputPortView in _inputPortViews) {
    [selectablePorts addObjectsFromArray:inputPortView.selectablePortPaths];
  }

  // Figure out which one of selectablePorts is already selected
  DEComponentIndexPath *focusedPortPath = nil;
  NSUInteger selectedPortComponent = self.focus.selectedPortComponent;
  DEIdentifier selectedPortID = self.focus.selectedPort;
  for (DEComponentIndexPath *indexPath in selectablePorts) {
    // If indexPath matches selectedPortID and selectedPortComponent then set it to focusedPortPath
    if (indexPath.port == selectedPortID) {
      // If there is going to be other subports (selected subport is valid), only consider this the focusedPort if the subport matches
      if (selectedPortComponent != NSNotFound) {
        if (selectedPortComponent == indexPath.subport) {
          focusedPortPath = indexPath;
        }
      } else {
        focusedPortPath = indexPath;
      }
    }
  }

  DEComponentIndexPath *nextPort = [selectablePorts
    firstObjectPassingTest:^BOOL(DEComponentIndexPath *candidate, NSUInteger idx, BOOL *stop) {
      return true;
    }
          relativeToObject:focusedPortPath
               inDirection:isForward
                  wrapping:YES];

  return nextPort;
}

- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId
{
  if (portId == _layerEnablePort.identifier || portId == _layerPreviewPort.identifier) {
    _howDirtyAmI |= DEPatchViewDirtyFlagLayerPorts;
    [self setNeedsReconfiguration];
  }
}

- (void)setLoopCount:(NSUInteger)loopCount
{
  if (self.showInfoDrawer) {
    _infoDrawerView.loopCount = loopCount;
  }
}

- (void)setEvaluationPercent:(std::optional<CGFloat>)evaluationPercent
{
  if (self.showInfoDrawer) {
    _infoDrawerView.evaluationPercent = evaluationPercent;
  }
}

- (void)setInputPortAsConnectionCreationTarget:(DEIdentifier)portID
{
  // Only works for inputs
  [_inputPortViews enumerateObjectsUsingBlock:^(DEPatchPortView *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
    obj.isPortSelected = (portID == obj.port.identifier);
  }];
}

@end
