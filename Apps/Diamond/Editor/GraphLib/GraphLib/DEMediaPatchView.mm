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

#import "DEMediaPatchView.h"

#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DEStyle.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Utils.h>
#import <Model/DEResourceInfo.h>
#import <OrigamiStyles/DEColor.h>
#import <DiamondPreferences/DEPreferences.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DEImageView.h>

#import "DEPatchPortView.h"

@interface DEMediaPatchView () <DEImageViewDelegate, DEPortValueObserver>

@end

@implementation DEMediaPatchView {
  DEImageView *_imagePreview;
  DEPatchPortView *_portView;
  NSImageView *_mediaTypeIcon;
  NSTextView *_assetNameView;
  NSTextView *_assetFileNameView;

  DEIdentifier _resourceID;
  DEResourceType _resourceType;
  NSImage *_resourceImage;
  NSString *_resourceName;
}

/*
 +-------------------------------+--+----+
 |                               |  |    |
 |   +------------------------+  |  |    |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   |        Image Preview   |  |  |    |
 |   |                        |  |  |  X |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   |                        |  |  |    |
 |   +------------------------+  |  |    |
 |                               |  |    |
 +-------------------------------+--+----+

 */

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];

  _imagePreview = [[DEImageView alloc] initWithFrame:NSZeroRect];
  _imagePreview.delegate = self;
  [self addSubview:_imagePreview];

  _mediaTypeIcon = [NSImageView new];
  [self addSubview:_mediaTypeIcon];

  _assetNameView = [NSTextView new];
  _assetNameView.editable = NO;
  _assetNameView.selectable = NO;
  _assetNameView.drawsBackground = NO;
  _assetNameView.font = [DEPatchViewLayout mediaAssetNameFont];
  _assetNameView.textColor = deColorOr([NSColor labelColor], [DEPatchViewLayout mediaAssetNameTextColor]);
  [self addSubview:_assetNameView];

  _assetFileNameView = [NSTextView new];
  _assetFileNameView.editable = NO;
  _assetFileNameView.selectable = NO;
  _assetFileNameView.drawsBackground = NO;
  _assetFileNameView.textContainer.lineBreakMode = NSLineBreakByTruncatingMiddle;
  _assetFileNameView.textContainer.maximumNumberOfLines = 1;
  _assetFileNameView.font = [DEPatchViewLayout mediaAssetFileNameFont];
  _assetFileNameView.textColor = deColorOr([NSColor labelColor], [DEPatchViewLayout mediaAssetFileNameColor]);
  [self addSubview:_assetFileNameView];
}

- (void)mountPatch:(DEPatchInstance *)patch
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, patch);
  [super mountPatch:patch];

  auto layout = [self.delegate patchLayoutByID:patch.identifier];
  if (![self _hasPreviewImage]) {
    [_assetNameView setString:layout.title];
  }
}

- (void)reconfigure
{
  // Note: This currently has the side effect of making sure that the resource is loaded
  // in the resource manager, so we can access information for it, even when initially added.
  [self precomputeResourceInformation];

  [self updateDimmed];
  [self updatePatchColors];
  [self determinePortViewState];
  [self recreatePortIfNecessary];
  [self remeasureFrameBounds];
  [self determineImagePreview];
  [self determineAssetFileName];

  [super reconfigure];
}

- (void)determineAssetFileName
{
  [_assetFileNameView setString:_resourceName];
  _assetFileNameView.toolTip = _resourceName;
}

- (void)remeasureFrameBounds
{
  auto patchLayout = [self.delegate patchLayoutByID:self.patchID];
  _assetNameView.frame = [patchLayout assetNameViewFrame];
  _portView.frame = patchLayout.portContainerViewFrame;
  _imagePreview.frame = [patchLayout mediaImagePreviewFrame];
  _assetFileNameView.frame = [patchLayout mediaAssetFileNameViewFrame];
  self.backgroundLayer.frame = [patchLayout mediaBackgroundLayerFrame];
  self.frame = patchLayout.frame;

  if (!_mediaTypeIcon.image) {
    NSImage *iconImage = nil;
    if ([self.patch.prototype isEqualToString:DEPatchPrototypeVideo]) {
      iconImage = [self.class bundleImageNamed:@"filmStrip"];
    } else if ([self.patch.prototype isEqualToString:DEPatchPrototypeSound]) {
      iconImage = [self.class bundleImageNamed:@"media"];
    } else if ([self.patch.prototype isEqualToString:DEPatchPrototypeLottieAnimation]) {
      iconImage = [self.class bundleImageNamed:@"lottieSmall"];
    } else if ([self.patch.prototype isEqualToString:DEPatchPrototypeImage]) {
      NSImage *const nsImage = [NSImage imageWithSystemSymbolName:@"photo" accessibilityDescription:@"photo"];
      NSImageSymbolConfiguration *const config =
        [NSImageSymbolConfiguration configurationWithPointSize:10 weight:NSFontWeightRegular];
      iconImage = [nsImage imageWithSymbolConfiguration:config];
    } else if ([self.patch.prototype isEqualToString:DEPatchPrototypeModel3D]) {
      NSImage *const nsImage = [NSImage imageWithSystemSymbolName:@"cube.fill" accessibilityDescription:@"3D model"];
      NSImageSymbolConfiguration *const sizeConfig =
        [NSImageSymbolConfiguration configurationWithPointSize:10 weight:NSFontWeightRegular];
      iconImage = [nsImage imageWithSymbolConfiguration:sizeConfig];
    }

    [iconImage setTemplate:YES];
    _mediaTypeIcon.image = iconImage;
    _mediaTypeIcon.contentTintColor = [NSColor grayColor];
    _mediaTypeIcon.frame = [patchLayout mediaTypeIconFrameWithSize:_mediaTypeIcon.image.size];
  }
}

- (void)updateLayer
{
  [super updateLayer];

  const auto colors = patchColors(DEPatchColorNormal, YES);
  self.backgroundLayer.backgroundColor = colors.background.CGColor;
}

#pragma mark - Private methods

- (BOOL)_hasPreviewImage
{
  return [self.patch.prototype isEqualToString:DEPatchPrototypeImage] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeVideo] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeLottieAnimation] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeSound] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeModel3D];
}

#pragma mark - Port View

- (nullable DEComponentIndexPath *)nextEditingPortInForwardDirection:(BOOL)isForward
{
  return nil; // unnecessary
}

- (void)precomputeResourceInformation
{
  DEPortModel *const output = [self.patch findOutputPortWithTag:DESplitterPortTagResult];
  _resourceType = [output resourceType];

  // First try to read resourceID from the output port (as value then as default value).
  DEValue *const outputVal = [self.portValuesManager readValueForPort:output ofPatch:self.patch];
  DEIdentifier resourceID = outputVal.opaqueValue ?: output.defaultValue.opaqueValue;
  if (!resourceID) {
    // Not found on the output, so read from the input (as value then as default value).
    DEPortModel *const input = [self.patch findInputPortWithTag:DESplitterPortTagInput];
    DEValue *const inputVal = [self.portValuesManager readValueForPort:input ofPatch:self.patch];
    resourceID = inputVal.opaqueValue ?: input.defaultValue.opaqueValue;
  }

  // Find the resource image for non-sound media patch and fill in a default image for sound media patch.
  NSImage *resourceImage = nil;
  const BOOL hasPreviewImage = [self _hasPreviewImage];
  if (hasPreviewImage) {
    // NOTE: -[DEResourceManager blockMainThreadImageForResourceID:] currently will make sure that the
    // resource is loaded for us, so it will make the resource availble for subsequent calls. This is a side
    // effect that we rely on when media is drag dropped into the patch graph to be immediately available.
    NSImage *const image =
      [self.resourceManager blockMainThreadImageForResourceID:resourceID
                                                  previewType:DEResourceManagerImagePreviewTypePatchPort];
    if ([self.patch.prototype isEqualToString:DEPatchPrototypeSound]) {
      resourceImage = [self.class bundleImageNamed:@"music_note"];
    } else if ([self.patch.prototype isEqualToString:DEPatchPrototypeModel3D]) {
      // Use a placeholder for 3D models since we don't have preview image generation yet
      NSImage *const nsImage = [NSImage imageWithSystemSymbolName:@"cube.fill" accessibilityDescription:@"3D model"];
      NSImageSymbolConfiguration *const sizeConfig =
        [NSImageSymbolConfiguration configurationWithPointSize:24 weight:NSFontWeightRegular];
      NSImage *const configuredImage = [nsImage imageWithSymbolConfiguration:sizeConfig];
      [configuredImage setTemplate:YES];
      resourceImage = configuredImage;
    } else if (image) {
      resourceImage = image;
    }
  }

  // Clear resourceID if we did not find an image, which means there was no resource found.
  if (!resourceImage) {
    resourceID = DEIdentifierInvalid;
  }

  _resourceID = resourceID;
  _resourceImage = resourceImage;

  _resourceName = [self.resourceManager resourceInfoForOpaque:_resourceID].name ?: @"";
}

- (void)determineImagePreview
{
  NSColor *const backgroundColor = [NSColor colorWithPatternImage:[self.class bundleImageNamed:@"CheckeredPreview"]];

  _imagePreview.image = _resourceImage;
  _imagePreview.toolTip = _resourceName;
  _imagePreview.backgroundColor = backgroundColor;
  _imagePreview.showFocusRingWhenDropTarget = YES;
  _imagePreview.canAcceptImageData = _resourceType == DEResourceTypeImage;
  if ([self.patch.prototype isEqualToString:DEPatchPrototypeModel3D]) {
    _imagePreview.contentTintColor = [NSColor grayColor];
  }
}

- (void)recreatePortIfNecessary
{
  if (!_portView) {
    const auto patchColor = DEPatchColorNormal;
    const auto colors = patchColors(patchColor, YES);

    NSArray<DEPortModel *> *outputs =
      DEPreferences.showHiddenPatchesAndPorts ? self.patch.outputs : self.patch.visibleOutputs;
    auto patchLayout = [self.delegate patchLayoutByID:self.patchID];

    DEPortModel *output = [self.patch findOutputPortWithTag:DESplitterPortTagResult];
    DEComponentIndexPath *path = [DEComponentIndexPath responder:DEEditorResponderPatchEditor
                                                           patch:self.patchID
                                                            port:output.identifier
                                                         isInput:NO];
    _portView = [[DEPatchPortView alloc] initWithPort:outputs[0]
                                               layout:patchLayout.outputPortLayouts[0]
                                   currentContainerID:self.currentContainer.identifier
                                      modelController:self.modelController
                                                 path:path
                                      resourceManager:self.resourceManager
                                       valueFormatter:self.valueFormatter
                                           patchColor:patchColor
                          extendedViewBackgroundColor:colors.title];
    [self addSubview:_portView];
    _portView.portViewDelegate = self;
  }
}

- (void)determinePortViewState
{
  const auto targetIsPortDot = (self.focus.target == DEEditorFocusTargetOutputPortDot);
  _portView.isPortSelected = targetIsPortDot && _portView.port.identifier == self.focus.selectedPort;
  _portView.isPortConnected = [self.connectedPorts containsObject:@(_portView.port.identifier)];
  _portView.isPortLooped = [self.loopedPorts containsObject:@(_portView.port.identifier)];
}

#pragma mark - Gesture Recognizers

- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer
{
  const CGPoint clickPoint = [recognizer locationInView:self];
  if (CGRectContainsPoint([_imagePreview frame], clickPoint)) {
    [self.delegate mediaPreviewOfType:_resourceType wasDoubleClickedForPorts:@[ @(self.mediaStoragePortID) ]];
  } else {
    [super doubleClick:recognizer];
  }
}

#pragma mark - DEImageViewDelegate

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithURL:(NSURL *)url
      sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  [self.delegate mediaPreviewWasUpdatedWithURL:url forPort:self.mediaStoragePortID];
}

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithData:(NSData *)data
                   ofType:(NSString *)type
       sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  NSString *extension = [DEResourceManager extensionForContentType:type];
  NSString *fileName = [@"Paste" stringByAppendingPathExtension:extension];
  [self.delegate mediaPreviewWasUpdatedWithData:data type:type fileName:fileName forPort:self.mediaStoragePortID];
}

- (void)imageViewDidDeleteResource:(DEImageView *)imageView
{
  [self.delegate mediaPreviewRemovedMediaForPort:_portView.port];
}

- (NSArray *)allowedFileExtensionsForImageView:(DEImageView *)imageView
{
  return [self.delegate validFileExtensionsForMediaPreviewOfType:self->_resourceType];
}

- (NSArray *)allowedPastedDataContentTypesForImageView:(DEImageView *)imageView
{
  return [self.delegate validPastedDataContentTypesForMediaPreview];
}

- (DEIdentifier)mediaStoragePortID
{
  // The visible port is the output, but we must write the value to the input, which
  // is stored and read to generate the output value.
  return self.patch.inputs.firstObject.identifier;
}

#pragma mark - Port Values

- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId
{
  // we only observe the preview so we know it should refresh.
  [self setNeedsReconfiguration];
}

- (void)setPortValuesManager:(DEPortValuesManager *)portValuesManager
{
  if (self.portValuesManager != portValuesManager) {
    [self.portValuesManager removeObserver:self];
    [super setPortValuesManager:portValuesManager];
    DEPortModel *outputPort = [self.patch findOutputPortWithTag:DESplitterPortTagResult];
    [self.portValuesManager addObserver:self forPort:outputPort.identifier];
  }
}

@end
