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

#import "DEDocumentInfoView.h"

#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <Common/DDocumentInfoModel.h>
#import <Common/DPlatformFileTypes.h>
#import <DEView/DEPassthroughVideoPreviewView.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kSheetWidth = 448;
static const CGFloat kSheetInset = 26;
static const CGFloat kWellSpacing = 10;
static const CGFloat kWellWidth = 124;
static const CGFloat kWellHeight = 96;

/// Shows one preview, either the image or the video. Click an empty well, or double-click a full one, to choose a file;
/// drop or paste one to replace it; press Delete to clear it.
D_FINAL_CLASS
@interface DEDocumentInfoPreviewWell : NSView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (instancetype)initWithVideo:(BOOL)video NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, getter=isVideo) BOOL video;
@property (nullable, nonatomic, readonly, strong) NSImage *image;
@property (nullable, nonatomic, readonly, copy) NSURL *videoURL;
@property (nonatomic, readonly, getter=isChanged) BOOL changed;

- (void)showImage:(nullable NSImage *)image;
- (void)showVideoURL:(nullable NSURL *)videoURL;
- (void)stopPlayback;

@end

@implementation DEDocumentInfoPreviewWell {
  NSImageView *_imageView;
  NSImageView *_plus;
  DEPassthroughVideoPreviewView *_playerView;
  NSButton *_playButton;
  id _timeObserver;
  BOOL _dropTarget;
}

- (instancetype)initWithVideo:(BOOL)video
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _video = video;
  self.wantsLayer = YES;
  self.layer.cornerRadius = 6;
  self.layer.masksToBounds = YES;
  self.accessibilityElement = YES;
  self.accessibilityRole = NSAccessibilityButtonRole;
  self.accessibilityLabel = video ? NSLocalizedString(@"Preview video", @"Document Info well for the preview video")
                                  : NSLocalizedString(@"Preview image", @"Document Info well for the preview image");
  self.accessibilityIdentifier = video ? @"document-info-preview-video" : @"document-info-preview-image";
  [self registerForDraggedTypes:video
          ? @[ NSPasteboardTypeFileURL ]
          : [@[ NSPasteboardTypeFileURL ] arrayByAddingObjectsFromArray:NSImage.imageTypes]];

  if (video) {
    [self _addVideoViews];
  } else {
    _imageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    [_imageView unregisterDraggedTypes];
    [_imageView setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                         forOrientation:NSLayoutConstraintOrientationHorizontal];
    [_imageView setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                         forOrientation:NSLayoutConstraintOrientationVertical];
    _imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [self _pinToEdges:_imageView inset:0];
  }

  _plus =
    [NSImageView imageViewWithImage:[[NSImage imageWithSystemSymbolName:@"plus" accessibilityDescription:nil]
                                      imageWithSymbolConfiguration:[NSImageSymbolConfiguration
                                                                     configurationWithPointSize:16
                                                                                         weight:NSFontWeightRegular]]];
  _plus.contentTintColor = NSColor.secondaryLabelColor;
  [_plus unregisterDraggedTypes];
  _plus.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:_plus];
  [NSLayoutConstraint activateConstraints:@[
    [_plus.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [_plus.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [self.widthAnchor constraintEqualToConstant:kWellWidth],
    [self.heightAnchor constraintEqualToConstant:kWellHeight],
  ]];
  [self _update];
  return self;
}

- (void)_addVideoViews
{
  _playerView = [[DEPassthroughVideoPreviewView alloc] initWithFrame:NSZeroRect];
  _playerView.controlsStyle = AVPlayerViewControlsStyleNone;
  _playerView.accessibilityElement = NO;
  [self _pinToEdges:_playerView inset:2];

  _playButton = [NSButton buttonWithTitle:@"" target:self action:@selector(_togglePlayback:)];
  _playButton.bordered = NO;
  _playButton.imagePosition = NSImageOnly;
  _playButton.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:_playButton];

  [NSLayoutConstraint activateConstraints:@[
    [_playButton.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [_playButton.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_playButton.widthAnchor constraintEqualToConstant:30],
    [_playButton.heightAnchor constraintEqualToConstant:30],
  ]];
}

- (void)_pinToEdges:(NSView *)view inset:(CGFloat)inset
{
  view.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:view];
  [NSLayoutConstraint activateConstraints:@[
    [view.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:inset],
    [view.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-inset],
    [view.topAnchor constraintEqualToAnchor:self.topAnchor constant:inset],
    [view.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-inset],
  ]];
}

#pragma mark - Content

- (void)showImage:(nullable NSImage *)image
{
  _image = image;
  _imageView.image = image;
  [self _update];
}

- (void)showVideoURL:(nullable NSURL *)videoURL
{
  [self stopPlayback];
  _videoURL = [videoURL copy];
  if (videoURL) {
    AVPlayer *player = [AVPlayer playerWithURL:videoURL];
    _playerView.player = player;
    auto __weak weakSelf = self;
    _timeObserver = [player addPeriodicTimeObserverForInterval:CMTimeMake(1, 10)
                                                         queue:dispatch_get_main_queue()
                                                    usingBlock:^(CMTime time) {
                                                      [weakSelf _updatePlaybackControls];
                                                    }];
  }
  [self _update];
}

- (BOOL)_isEmpty
{
  return _video ? !_videoURL : !_image;
}

- (void)_update
{
  const BOOL empty = [self _isEmpty];
  _plus.hidden = !empty;
  _playerView.hidden = empty;
  _playButton.hidden = empty;
  self.toolTip = empty
    ? (_video ? NSLocalizedString(@"Choose a video, such as a screen recording of the Viewer",
                                  @"Tooltip on the empty preview video well in Document Info")
              : NSLocalizedString(@"Choose an image", @"Tooltip on the empty preview image well in Document Info"))
    : nil;
  [self _updatePlaybackControls];
  [self _updateAppearance];
}

- (void)_markChanged
{
  _changed = YES;
}

#pragma mark - Playback

- (void)_updatePlaybackControls
{
  AVPlayer *player = _playerView.player;
  if (!player) {
    return;
  }
  const BOOL playing = player.rate != 0;
  _playButton.image = [[NSImage imageWithSystemSymbolName:playing ? @"pause.circle.fill" : @"play.circle.fill"
                                 accessibilityDescription:nil]
    imageWithSymbolConfiguration:[[NSImageSymbolConfiguration configurationWithPointSize:24 weight:NSFontWeightRegular]
                                   configurationByApplyingConfiguration:[NSImageSymbolConfiguration
                                                                          configurationWithPaletteColors:@[
                                                                            NSColor.whiteColor,
                                                                            [NSColor colorWithWhite:0 alpha:0.45]
                                                                          ]]]];
  _playButton.accessibilityLabel = playing ? NSLocalizedString(@"Pause", @"Pause the preview video in Document Info")
                                           : NSLocalizedString(@"Play", @"Play the preview video in Document Info");
}

- (void)_togglePlayback:(id)sender
{
  AVPlayer *player = _playerView.player;
  if (player.rate != 0) {
    [player pause];
  } else {
    const CMTime duration = player.currentItem.duration;
    if (CMTIME_IS_NUMERIC(duration) && CMTimeCompare(player.currentTime, duration) >= 0) {
      [player seekToTime:kCMTimeZero];
    }
    [player play];
  }
  [self _updatePlaybackControls];
}

- (void)stopPlayback
{
  AVPlayer *player = _playerView.player;
  if (_timeObserver) {
    [player removeTimeObserver:_timeObserver];
    _timeObserver = nil;
  }
  [player pause];
  _playerView.player = nil;
}

- (void)dealloc
{
  if (_timeObserver) {
    [_playerView.player removeTimeObserver:_timeObserver];
  }
}

#pragma mark - Appearance

- (void)viewDidChangeEffectiveAppearance
{
  [super viewDidChangeEffectiveAppearance];
  [self _updateAppearance];
}

- (void)_updateAppearance
{
  [self.effectiveAppearance performAsCurrentDrawingAppearance:^{
    const BOOL highlighted = self->_dropTarget || self.window.firstResponder == self;
    self.layer.borderWidth = highlighted ? 2 : 1;
    self.layer.borderColor = (highlighted ? NSColor.controlAccentColor : NSColor.separatorColor).CGColor;
    self.layer.backgroundColor = NSColor.controlBackgroundColor.CGColor;
  }];
}

#pragma mark - Mouse and keyboard

- (nullable NSView *)hitTest:(NSPoint)point
{
  NSView *hit = [super hitTest:point];
  if (!hit || hit == _playButton) {
    return hit;
  }
  return self;
}

- (BOOL)acceptsFirstResponder
{
  return YES;
}

- (BOOL)becomeFirstResponder
{
  [self _updateAppearance];
  return YES;
}

- (BOOL)resignFirstResponder
{
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _updateAppearance];
  });
  return YES;
}

- (void)mouseDown:(NSEvent *)event
{
  [self.window makeFirstResponder:self];
  if ([self _isEmpty] || event.clickCount == 2) {
    [self _openPanel];
  }
}

- (BOOL)accessibilityPerformPress
{
  [self _openPanel];
  return YES;
}

- (void)keyDown:(NSEvent *)event
{
  NSString *key = event.charactersIgnoringModifiers;
  if (key.length == 1) {
    switch ([key characterAtIndex:0]) {
      case NSDeleteCharacter:
      case NSDeleteFunctionKey:
      case NSBackspaceCharacter:
        [self delete:nil];
        return;
      case ' ':
        [self _openPanel];
        return;
      default:
        break;
    }
  }
  [super keyDown:event];
}

- (void)delete:(nullable id)sender
{
  if ([self _isEmpty]) {
    NSBeep();
    return;
  }
  if (_video) {
    [self showVideoURL:nil];
  } else {
    [self showImage:nil];
  }
  [self _markChanged];
}

- (void)paste:(nullable id)sender
{
  if (![self _takeFromPasteboard:NSPasteboard.generalPasteboard]) {
    NSBeep();
  }
}

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item
{
  if (item.action == @selector(delete:)) {
    return ![self _isEmpty];
  }
  if (item.action == @selector(paste:)) {
    return [self _canTakeFromPasteboard:NSPasteboard.generalPasteboard];
  }
  return NO;
}

#pragma mark - Files

- (UTType *)_contentType
{
  return _video ? UTTypeMovie : UTTypeImage;
}

- (void)_openPanel
{
  NSWindow *window = self.window;
  if (!window) {
    return;
  }
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.canChooseFiles = YES;
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
  panel.allowedFileTypes = _video ? [DPlatformFileTypes videoTypes] : [DPlatformFileTypes imageTypes];
  auto __weak weakSelf = self;
  [panel beginSheetModalForWindow:window
                completionHandler:^(NSModalResponse response) {
                  if (response == NSModalResponseOK) {
                    [weakSelf _takeFileURL:panel.URL];
                  }
                }];
}

- (BOOL)_takeFileURL:(nullable NSURL *)URL
{
  if (!URL.isFileURL) {
    return NO;
  }
  if (_video) {
    [self showVideoURL:URL];
  } else {
    NSImage *image = [[NSImage alloc] initWithContentsOfURL:URL];
    if (!image) {
      return NO;
    }
    [self showImage:image];
  }
  [self _markChanged];
  return YES;
}

- (NSDictionary<NSPasteboardReadingOptionKey, id> *)_fileReadingOptions
{
  return @{
    NSPasteboardURLReadingFileURLsOnlyKey : @YES,
    NSPasteboardURLReadingContentsConformToTypesKey : @[ [self _contentType].identifier ],
  };
}

- (BOOL)_canTakeFromPasteboard:(NSPasteboard *)pasteboard
{
  return [pasteboard canReadObjectForClasses:@[ NSURL.class ] options:[self _fileReadingOptions]] ||
    (!_video && [NSImage canInitWithPasteboard:pasteboard]);
}

- (BOOL)_takeFromPasteboard:(NSPasteboard *)pasteboard
{
  NSURL *URL = DESafeCastToClass(
    [pasteboard readObjectsForClasses:@[ NSURL.class ] options:[self _fileReadingOptions]].firstObject, NSURL);
  if (URL) {
    return [self _takeFileURL:URL];
  }
  if (_video) {
    return NO;
  }
  NSImage *image = [[NSImage alloc] initWithPasteboard:pasteboard];
  if (!image) {
    return NO;
  }
  [self showImage:image];
  [self _markChanged];
  return YES;
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
  return [self draggingUpdated:sender];
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender
{
  _dropTarget = [self _canTakeFromPasteboard:sender.draggingPasteboard];
  [self _updateAppearance];
  return _dropTarget ? NSDragOperationCopy : NSDragOperationNone;
}

- (void)draggingExited:(nullable id<NSDraggingInfo>)sender
{
  _dropTarget = NO;
  [self _updateAppearance];
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
  [self draggingExited:sender];
  return [self _takeFromPasteboard:sender.draggingPasteboard];
}

@end

@implementation DEDocumentInfoView {
  __weak id<DEDocumentInfoViewDelegate> _delegate;
  DDocumentInfoModel *_initialModel;
  NSTextField *_nameField;
  NSTextView *_descriptionField;
  NSTextField *_authorField;
  NSTextField *_versionField;
  DEDocumentInfoPreviewWell *_imageWell;
  DEDocumentInfoPreviewWell *_videoWell;
  NSButton *_doneButton;
}

- (instancetype)initWithModel:(DDocumentInfoModel *)model delegate:(id<DEDocumentInfoViewDelegate>)delegate
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  _initialModel = model;

  self.accessibilityIdentifier = @"document-info-sheet";
  self.orientation = NSUserInterfaceLayoutOrientationVertical;
  self.distribution = NSStackViewDistributionFill;
  self.alignment = NSLayoutAttributeLeading;
  self.edgeInsets = NSEdgeInsetsMake(22, kSheetInset, 22, kSheetInset);
  self.spacing = 16;
  [self.widthAnchor constraintEqualToConstant:kSheetWidth].active = YES;

  NSTextField *title = [NSTextField
    labelWithString:NSLocalizedString(@"Document Info", @"Title of the Origami Studio document information sheet")];
  title.font = [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold];
  title.alignment = NSTextAlignmentCenter;
  [self _addFullWidthRow:title];
  [self setCustomSpacing:20 afterView:title];

  _nameField = [self _fieldWithValue:model.name identifier:@"document-info-name"];
  [self _addFullWidthRow:[self _label:NSLocalizedString(@"Name", @"Label for the name of an Origami Studio document")
                                above:_nameField]];

  NSScrollView *descriptionScrollView = [NSTextView scrollableTextView];
  descriptionScrollView.borderType = NSBezelBorder;
  [descriptionScrollView.heightAnchor constraintEqualToConstant:116].active = YES;
  _descriptionField = DESafeCastToClass(descriptionScrollView.documentView, NSTextView);
  _descriptionField.richText = NO;
  _descriptionField.importsGraphics = NO;
  _descriptionField.allowsUndo = NO;
  _descriptionField.font = [NSFont systemFontOfSize:NSFont.systemFontSize];
  _descriptionField.textContainerInset = NSMakeSize(4, 5);
  _descriptionField.string = model.detailedDescription ?: @"";
  _descriptionField.accessibilityIdentifier = @"document-info-description";
  NSString *description =
    NSLocalizedString(@"Description", @"Label for the text describing an Origami Studio document");
  _descriptionField.accessibilityLabel = description;
  [self _addFullWidthRow:[self _label:description above:descriptionScrollView]];

  _authorField = [self _fieldWithValue:model.author identifier:@"document-info-author"];
  _versionField = [self _fieldWithValue:model.version identifier:@"document-info-version"];
  NSStackView *author = [self _label:NSLocalizedString(@"Author", @"Label for the author of an Origami Studio document")
                               above:_authorField];
  NSStackView *version =
    [self _label:NSLocalizedString(@"Version", @"Label for the version of an Origami Studio document")
           above:_versionField];
  [version.widthAnchor constraintGreaterThanOrEqualToConstant:92].active = YES;
  NSLayoutConstraint *versionWidth = [version.widthAnchor constraintEqualToConstant:92];
  versionWidth.priority = NSLayoutPriorityDefaultHigh - 1;
  versionWidth.active = YES;
  [author setHuggingPriority:NSLayoutPriorityDefaultLow - 1 forOrientation:NSLayoutConstraintOrientationHorizontal];
  NSStackView *authorVersion = [NSStackView stackViewWithViews:@[ author, version ]];
  authorVersion.spacing = 16;
  authorVersion.alignment = NSLayoutAttributeTop;
  [self _addFullWidthRow:authorVersion];

  _imageWell = [[DEDocumentInfoPreviewWell alloc] initWithVideo:NO];
  [_imageWell showImage:model.previewImage];
  _videoWell = [[DEDocumentInfoPreviewWell alloc] initWithVideo:YES];
  [_videoWell showVideoURL:model.previewVideoURL];
  NSStackView *gallery = [NSStackView stackViewWithViews:@[
    [self _well:_imageWell
        caption:NSLocalizedString(@"Image", @"Caption under the preview image well in Document Info")],
    [self _well:_videoWell
        caption:NSLocalizedString(@"Video", @"Caption under the preview video well in Document Info")],
  ]];
  gallery.spacing = kWellSpacing;
  gallery.alignment = NSLayoutAttributeTop;
  NSStackView *previewField =
    [self _label:NSLocalizedString(@"Previews", @"Heading for the preview image and video in Document Info")
           above:gallery];
  [self _addFullWidthRow:previewField];
  NSTextField *hint = [NSTextField
    wrappingLabelWithString:NSLocalizedString(@"Select and press Delete to clear.",
                                              @"Keyboard instructions below the preview wells in Document Info")];
  hint.font = [NSFont systemFontOfSize:11];
  hint.textColor = NSColor.secondaryLabelColor;
  [self setCustomSpacing:8 afterView:previewField];
  [self _addFullWidthRow:hint];

  _doneButton = [NSButton buttonWithTitle:NSLocalizedString(@"Done", nil) target:self action:@selector(_done:)];
  _doneButton.keyEquivalent = @"\r";
  _doneButton.accessibilityIdentifier = @"document-info-done";
  [_doneButton.widthAnchor constraintGreaterThanOrEqualToConstant:76].active = YES;
  NSView *footer = [[NSView alloc] initWithFrame:NSZeroRect];
  _doneButton.translatesAutoresizingMaskIntoConstraints = NO;
  [footer addSubview:_doneButton];
  [NSLayoutConstraint activateConstraints:@[
    [_doneButton.trailingAnchor constraintEqualToAnchor:footer.trailingAnchor],
    [_doneButton.topAnchor constraintEqualToAnchor:footer.topAnchor],
    [_doneButton.bottomAnchor constraintEqualToAnchor:footer.bottomAnchor],
  ]];
  [self _addFullWidthRow:footer];

  _nameField.nextKeyView = _descriptionField;
  _descriptionField.nextKeyView = _authorField;
  _authorField.nextKeyView = _versionField;
  _versionField.nextKeyView = _imageWell;
  _imageWell.nextKeyView = _videoWell;
  _videoWell.nextKeyView = _doneButton;
  _doneButton.nextKeyView = _nameField;
  return self;
}

- (void)viewDidMoveToWindow
{
  [super viewDidMoveToWindow];
  self.window.initialFirstResponder = _nameField;
}

- (void)_addFullWidthRow:(NSView *)row
{
  [self addArrangedSubview:row];
  [row.widthAnchor constraintEqualToAnchor:self.widthAnchor constant:-2 * kSheetInset].active = YES;
}

- (NSTextField *)_fieldWithValue:(nullable NSString *)value identifier:(NSString *)identifier
{
  NSTextField *field = [NSTextField textFieldWithString:value ?: @""];
  field.usesSingleLineMode = YES;
  field.accessibilityIdentifier = identifier;
  [field.heightAnchor constraintGreaterThanOrEqualToConstant:26].active = YES;
  return field;
}

- (NSStackView *)_label:(NSString *)text above:(NSView *)content
{
  NSTextField *label = [NSTextField labelWithString:text];
  NSStackView *field = [NSStackView stackViewWithViews:@[ label, content ]];
  field.orientation = NSUserInterfaceLayoutOrientationVertical;
  field.alignment = NSLayoutAttributeLeading;
  field.spacing = 5;
  if (NSTextField *textField = DESafeCastToClass(content, NSTextField)) {
    textField.accessibilityLabel = text;
  }
  [content.widthAnchor constraintEqualToAnchor:field.widthAnchor].active = YES;
  return field;
}

- (NSStackView *)_well:(DEDocumentInfoPreviewWell *)well caption:(NSString *)text
{
  NSTextField *caption = [NSTextField labelWithString:text];
  caption.font = [NSFont systemFontOfSize:11];
  caption.textColor = NSColor.secondaryLabelColor;
  caption.accessibilityElement = NO;
  NSStackView *column = [NSStackView stackViewWithViews:@[ well, caption ]];
  column.orientation = NSUserInterfaceLayoutOrientationVertical;
  column.alignment = NSLayoutAttributeLeading;
  column.spacing = 4;
  return column;
}

#pragma mark - Previews

- (nullable NSURL *)chosenPreviewVideoURL
{
  return _videoWell.isChanged ? _videoWell.videoURL : nil;
}

- (void)stopPlayback
{
  [_videoWell stopPlayback];
}

- (DDocumentInfoModel *)updatedModelFromModel:(DDocumentInfoModel *)model
{
  if (![_nameField.stringValue isEqualToString:_initialModel.name ?: @""]) {
    model = [model modelWithName:_nameField.stringValue];
  }
  if (![_descriptionField.string isEqualToString:_initialModel.detailedDescription ?: @""]) {
    model = [model modelWithDetailedDescription:_descriptionField.string];
  }
  if (![_authorField.stringValue isEqualToString:_initialModel.author ?: @""]) {
    model = [model modelWithAuthor:_authorField.stringValue];
  }
  if (![_versionField.stringValue isEqualToString:_initialModel.version ?: @""]) {
    model = [model modelWithVersion:_versionField.stringValue];
  }
  if (_imageWell.isChanged) {
    model = [model modelWithPreviewImage:_imageWell.image];
  }
  if (_videoWell.isChanged && !_videoWell.videoURL) {
    model = [model modelByClearingPreviewVideo];
  }
  return model;
}

#pragma mark - Actions

- (BOOL)performKeyEquivalent:(NSEvent *)event
{
  const NSEventModifierFlags modifiers =
    NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl;
  if (self.window.firstResponder == _descriptionField && !(event.modifierFlags & modifiers) &&
      [event.charactersIgnoringModifiers isEqualToString:@"\r"]) {
    [_descriptionField keyDown:event];
    return YES;
  }
  return [super performKeyEquivalent:event];
}

- (void)_done:(id)sender
{
  [_delegate documentInfoViewDidFinish:self];
}

- (void)cancelOperation:(nullable id)sender
{
  [_delegate documentInfoViewDidCancel:self];
}

@end

NS_ASSUME_NONNULL_END
