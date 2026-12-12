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

#import "DEMediaValueViewController.h"

#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>

#import <DEView/DEPassthroughVideoPreviewView.h>
#import <EditorLib/DEGraphComponentResponder.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorLib/NSView+FirstResponder.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo+Utils.h>
#import <OrigamiStyles/DEColor.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DEInspectorMediaUtils.h>
#import <ViewUtils/DEMultiParameterAction.h>

using namespace diamond::inspector;

@interface DEMediaValueViewController () <DEImageViewDelegate, DEPassthroughVideoPreviewViewDelegate> {
}
@end
static const CGFloat kDEVideoPlayerPadding = 2.0;

@implementation DEMediaValueViewController {
  DEResourceManager *_resourceManager;
  DEImageView *_imageView;
  DEResourceType _resourceType;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  NSClickGestureRecognizer *_doubleClickGestureRecognizer;
  NSClickGestureRecognizer *_videoSingleClickGestureRecognizer;
  DEValue *_defaultValue;
  NSImage *_previewImage;
  BOOL _isInput;
  DEPortValueLocation _location;
  DEPassthroughVideoPreviewView *_videoPlayerView;
}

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

  _isInput = isInput;

  if (model.typeInfo.type == DEValueType::IMAGE) {
    _resourceType = DEResourceTypeImage;
  } else if (model.typeInfo.type == DEValueType::VIDEO) {
    _resourceType = DEResourceTypeVideo;
  } else if (model.typeInfo.type == DEValueType::SOUND) {
    _resourceType = DEResourceTypeSound;
  } else if (model.typeInfo.type == DEValueType::LOTTIE_ANIMATION) {
    _resourceType = DEResourceTypeLottieAnimation;
  } else if (model.typeInfo.type == DEValueType::MODEL_3D) {
    _resourceType = DEResourceTypeModel3D;
  }

  _resourceManager = resourceManager;
  _defaultValue = model.defaultValue;
  _location = location;

  [self _loadPreviewImage];

  return self;
}

- (void)subclassConfigureLoadedView
{
  if (_resourceType == DEResourceTypeVideo && _location == DEPortValueLocationValueInspectorPopover) {
    CGRect videoFrame = CGRectInset(self.view.bounds, kDEVideoPlayerPadding, kDEVideoPlayerPadding);
    _videoPlayerView = [[DEPassthroughVideoPreviewView alloc] initWithFrame:videoFrame];
    _videoPlayerView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _videoPlayerView.controlsStyle = AVPlayerViewControlsStyleNone;
    _videoPlayerView.videoPlayerActionDelegate = self;

    // Load the video resource
    DEIdentifier resourceID = [self _resourceID];
    if (resourceID) {
      NSURL *videoURL = [_resourceManager previewURLForMedia:resourceID];
      if (videoURL) {
        AVPlayer *player = [AVPlayer playerWithURL:videoURL];
        _videoPlayerView.player = player;
        [player play];
      }
    }

    [self.view addSubview:_videoPlayerView];

    // Add single-click gesture to self.view to catch clicks that pass through from _videoPlayerView
    _videoSingleClickGestureRecognizer =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clickedVideoPreview:)];
    _videoSingleClickGestureRecognizer.numberOfClicksRequired = 1;
    [self.view addGestureRecognizer:_videoSingleClickGestureRecognizer];

    // Add double-click gesture for detaching
    _doubleClickGestureRecognizer =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(doubleClickedImagePreview:)];
    _doubleClickGestureRecognizer.numberOfClicksRequired = 2;
    [_videoPlayerView addGestureRecognizer:_doubleClickGestureRecognizer];
  } else {
    _imageView = [[DEImageView alloc] initWithFrame:self.view.bounds];
    _imageView.animates = NO;
    _imageView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [_imageView setImage:_previewImage];
    NSString *tooltip = @"";
    [_imageView setToolTip:tooltip];

    if (_location == DEPortValueLocationValueInspectorPopover || _location == DEPortValueLocationLoopPopover) {
      [_imageView setBackgroundColor:[NSColor clearColor]];
    } else {
      NSColor *backgroundColor = [NSColor colorWithPatternImage:[self.class bundleImageNamed:@"CheckeredPreview"]];
      [_imageView setBackgroundColor:backgroundColor];
    }

    [_imageView setShowFocusRingWhenDropTarget:_isInput];
    [_imageView setCanAcceptImageData:_resourceType == DEResourceTypeImage];
    [_imageView setUserInteractionEnabled:_isInput];
    [_imageView setEditable:self.isEnabled];
    [_imageView setAllowsCutCopyPaste:self.isEnabled];
    // Only set delegate if an input, as outputs should not be able to change.
    if (_isInput) {
      [_imageView setDelegate:self];
    }
    [self.view addSubview:_imageView];

    _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                        action:@selector(clickedImagePreview:)];
    [_imageView addGestureRecognizer:_clickGestureRecognizer];

    _doubleClickGestureRecognizer =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(doubleClickedImagePreview:)];
    _doubleClickGestureRecognizer.numberOfClicksRequired = 2;
    [_imageView addGestureRecognizer:_doubleClickGestureRecognizer];
  }
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  _imageView.alphaValue = DEStyle.fbePrimaryAlpha;
}

+ (BOOL)supportsCustomSize
{
  return YES;
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  if (location == DEPortValueLocationValueInspectorPopover &&
      (port.typeInfo.type == DEValueType::IMAGE || port.typeInfo.type == DEValueType::VIDEO)) {
    return [DEStyle mediaImagePortSize];
  }

  return [DEStyle mediaPortSize];
}

- (void)layoutDisplayValue
{
  [self _loadPreviewImage];

  NSString *tooltip = [_resourceManager tooltipForResource:[self _resourceID]] ?: @"";
  [_imageView setToolTip:tooltip];
}

- (void)clickedImagePreview:(NSGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
    if (![_imageView de_isFirstResponder]) {
      [_imageView.window makeFirstResponder:_imageView];
    }
  }
}

- (void)clickedVideoPreview:(NSGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    _videoPlayerView.selected = YES;
    [_videoPlayerView.window makeFirstResponder:_videoPlayerView];
  }
}

#pragma mark - First Responder

- (void)copy:(id)sender
{
  if (_resourceType == DEResourceTypeVideo) {
    [self videoPreviewViewPerformCopy:_videoPlayerView];
  }
}

- (void)doubleClickedImagePreview:(NSGestureRecognizer *)gesture
{
  [[self.view de_sendAction] mediaPreviewOfType:self->_resourceType wasDoubleClickedForPorts:@[ @(self.path.port) ]];
}

#pragma mark - Private methods

- (DEIdentifier)_resourceID
{
  return self.value.opaqueValue ?: _defaultValue.opaqueValue;
}

- (void)_loadPreviewImage
{
  const DEIdentifier resourceID = [self _resourceID];
  if (resourceID) {
    if (self.value.type == DEValueType::SOUND) {
      _previewImage = [self.class bundleImageNamed:@"music_note"];
      [self _didLoadPreviewImage];
    } else if (self.value.type == DEValueType::MODEL_3D) {
      NSImage *const nsImage = [NSImage imageWithSystemSymbolName:@"cube.fill" accessibilityDescription:@"3D model"];
      NSImageSymbolConfiguration *const sizeConfig =
        [NSImageSymbolConfiguration configurationWithPointSize:24 weight:NSFontWeightRegular];
      NSImage *const configuredImage = [nsImage imageWithSymbolConfiguration:sizeConfig];
      [configuredImage setTemplate:YES];
      _previewImage = configuredImage;
      _imageView.contentTintColor = [NSColor grayColor];
      [self _didLoadPreviewImage];
    } else {
      auto __weak weakSelf = self;
      [_resourceManager
        asyncImageForResourceID:resourceID
                    previewType:_location == DEPortValueLocationPatch ? DEResourceManagerImagePreviewTypePatchPort
                                                                      : DEResourceManagerImagePreviewTypeFull
           mainThreadCompletion:^(NSImage *_Nullable image) {
             if (auto strongSelf = weakSelf) {
               if (resourceID == [strongSelf _resourceID]) {
                 strongSelf->_previewImage = image;
                 [strongSelf _didLoadPreviewImage];
               }
             }
           }];
    }
  } else {
    _previewImage = nil;
    [self _didLoadPreviewImage];
  }
}

- (void)_didLoadPreviewImage
{
  [_imageView setImage:_previewImage];
}

#pragma mark - DEImageViewDelegate

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithURL:(NSURL *)url
      sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  [[self.view de_sendAction] mediaPreviewWasUpdatedWithURL:url forPort:self.port.identifier];
}

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithData:(NSData *)data
                   ofType:(NSString *)type
       sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  NSString *extension = [DEResourceManager extensionForContentType:type];
  NSString *fileName = [@"Paste" stringByAppendingPathExtension:extension];
  [[self de_sendAction] mediaPreviewWasUpdatedWithData:data type:type fileName:fileName forPort:self.port.identifier];
}

- (void)imageViewDidDeleteResource:(DEImageView *)imageView
{
  [[self.view de_sendAction] mediaPreviewRemovedMediaForPort:self.port];
}

- (NSArray *)allowedFileExtensionsForImageView:(DEImageView *)imageView
{
  return [[self.view de_sendAction] validFileExtensionsForMediaPreviewOfType:self->_resourceType];
}

- (NSArray *)allowedPastedDataContentTypesForImageView:(DEImageView *)imageView
{
  return [[self.view de_sendAction] validPastedDataContentTypesForMediaPreview];
}

- (void)enableVideoPreviewInteraction
{
  if (_videoPlayerView) {
    _videoPlayerView.allowInteraction = YES;
  }
}

#pragma mark - DEPassthroughVideoPreviewViewDelegate

- (void)videoPreviewViewPerformCopy:(DEPassthroughVideoPreviewView *)view
{
  DEIdentifier resourceID = [self _resourceID];
  if (!resourceID) {
    return;
  }

  DEResourceInfo *resourceInfo = [_resourceManager resourceInfoForOpaque:resourceID];
  if (!resourceInfo) {
    return;
  }

  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard clearContents];

  NSURL *videoURL = [resourceInfo URLForType:DEResourceInfoURLTypeFile];
  if (videoURL) {
    [pasteboard writeObjects:@[ videoURL ]];
  }

  [DEResourceInfo writeResourceInfos:@[ resourceInfo ] toPasteboard:pasteboard];
}

@end
