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

#import "DEJImagePlugin.h"

#import "DEJNode.h"
#import "DEJNodeType.h"

/// Height of the thumbnail image in the cell.
static const CGFloat kThumbnailHeight = 18.0;
/// Maximum width for the popover image preview.
static const CGFloat kPopoverMaxWidth = 500.0;
/// Maximum height for the popover image preview.
static const CGFloat kPopoverMaxHeight = 400.0;
/// Padding inside the popover.
static const CGFloat kPopoverPadding = 12.0;

/// Minimum length of a base64 string to consider as a potential image.
static const NSUInteger kMinBase64Length = 16;

/// Background queue for image decoding.
static dispatch_queue_t _imageDecodeQueue(void)
{
  static dispatch_queue_t queue;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    queue = dispatch_queue_create("com.meta.visualjsoneditor.image-decode", DISPATCH_QUEUE_CONCURRENT);
  });
  return queue;
}

#pragma mark - DEJImageEditorView

@interface DEJImageEditorView : NSView
@property (nonatomic, strong) NSImageView *thumbnailView;
@property (nonatomic, strong) NSTextField *formatLabel;
@property (nonatomic, strong) NSButton *overflowIndicator;
@property (nonatomic, strong) NSProgressIndicator *spinner;
@property (nonatomic, strong) NSImage *decodedImage;
@property (nonatomic, copy) NSString *base64String;
@property (nonatomic, assign) DEJImageFormat imageFormat;
/// Generation counter to discard stale decode results (cell reuse).
@property (nonatomic, assign) NSUInteger decodeGeneration;
@end

@implementation DEJImageEditorView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    [self setupViews];
  }
  return self;
}

- (void)setupViews
{
  // Thumbnail image view
  _thumbnailView = [[NSImageView alloc] initWithFrame:NSZeroRect];
  _thumbnailView.imageScaling = NSImageScaleProportionallyUpOrDown;
  _thumbnailView.imageAlignment = NSImageAlignCenter;
  _thumbnailView.translatesAutoresizingMaskIntoConstraints = NO;
  _thumbnailView.hidden = YES;
  [self addSubview:_thumbnailView];

  // Spinner for async loading
  _spinner = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
  _spinner.style = NSProgressIndicatorStyleSpinning;
  _spinner.controlSize = NSControlSizeSmall;
  _spinner.translatesAutoresizingMaskIntoConstraints = NO;
  _spinner.displayedWhenStopped = NO;
  [self addSubview:_spinner];

  // Format label (e.g. "PNG", "JPEG")
  _formatLabel = [NSTextField labelWithString:@""];
  _formatLabel.font = [NSFont systemFontOfSize:10.0 weight:NSFontWeightMedium];
  _formatLabel.textColor = [NSColor secondaryLabelColor];
  _formatLabel.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:_formatLabel];

  // Overflow indicator (arrow.forward.circle) for opening the popover
  NSImage *overflowImage = [NSImage imageWithSystemSymbolName:@"arrow.forward.circle"
                                     accessibilityDescription:@"View full image"];
  if (overflowImage == nil) {
    overflowImage = [NSImage imageNamed:NSImageNameFollowLinkFreestandingTemplate];
  }
  _overflowIndicator = [NSButton buttonWithImage:overflowImage target:self action:@selector(showImagePopover)];
  _overflowIndicator.translatesAutoresizingMaskIntoConstraints = NO;
  _overflowIndicator.bordered = NO;
  _overflowIndicator.bezelStyle = NSBezelStyleInline;
  _overflowIndicator.imagePosition = NSImageOnly;
  _overflowIndicator.contentTintColor = [NSColor tertiaryLabelColor];
  [self addSubview:_overflowIndicator];

  CGFloat indicatorSize = 16.0;

  [NSLayoutConstraint activateConstraints:@[
    [_thumbnailView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_thumbnailView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_thumbnailView.heightAnchor constraintEqualToConstant:kThumbnailHeight],

    [_spinner.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_spinner.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_formatLabel.leadingAnchor constraintEqualToAnchor:_thumbnailView.trailingAnchor constant:6.0],
    [_formatLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_overflowIndicator.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_overflowIndicator.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_overflowIndicator.widthAnchor constraintEqualToConstant:indicatorSize],
    [_overflowIndicator.heightAnchor constraintEqualToConstant:indicatorSize],
  ]];
}

- (void)configureWithBase64String:(NSString *)base64String format:(DEJImageFormat)format
{
  _base64String = [base64String copy];
  _imageFormat = format;
  _decodedImage = nil;

  // Reset UI
  _thumbnailView.image = nil;
  _thumbnailView.hidden = YES;
  _formatLabel.stringValue = [DEJImagePlugin nameForImageFormat:format];

  // Bump generation counter so any in-flight decode for a previous value is discarded
  NSUInteger generation = ++_decodeGeneration;

  // Show spinner while decoding
  [_spinner startAnimation:nil];

  // Strip data URI prefix before decoding (e.g. "data:image/png;base64,")
  NSString *b64 = _base64String;
  NSRange commaRange = [b64 rangeOfString:@","];
  if (commaRange.location != NSNotFound && commaRange.location < 64) {
    b64 = [b64 substringFromIndex:commaRange.location + 1];
  }

  // Decode on background queue
  auto __weak weakSelf = self;
  dispatch_async(_imageDecodeQueue(), ^{
    NSData *data = [[NSData alloc] initWithBase64EncodedString:b64 options:NSDataBase64DecodingIgnoreUnknownCharacters];
    NSImage *image = nil;
    if (data != nil) {
      image = [[NSImage alloc] initWithData:data];
    }

    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf _applyDecodedImage:image generation:generation];
    });
  });
}

- (void)_applyDecodedImage:(NSImage *)image generation:(NSUInteger)generation
{
  // Stale result — cell was reused for a different node
  if (generation != _decodeGeneration) {
    return;
  }

  [_spinner stopAnimation:nil];

  if (image == nil) {
    _formatLabel.stringValue = @"(invalid)";
    return;
  }

  _decodedImage = image;

  // Calculate thumbnail width maintaining aspect ratio
  NSSize imageSize = image.size;
  CGFloat aspectRatio = (imageSize.height > 0) ? imageSize.width / imageSize.height : 1.0;
  CGFloat thumbnailWidth = kThumbnailHeight * aspectRatio;

  // Update width constraint
  for (NSLayoutConstraint *c in _thumbnailView.constraints) {
    if (c.firstAttribute == NSLayoutAttributeWidth) {
      [_thumbnailView removeConstraint:c];
    }
  }
  [_thumbnailView.widthAnchor constraintEqualToConstant:thumbnailWidth].active = YES;

  _thumbnailView.image = image;
  _thumbnailView.hidden = NO;
}

#pragma mark - Hit Testing

- (NSView *)hitTest:(NSPoint)point
{
  NSPoint localPoint = [self convertPoint:point fromView:self.superview];

  if (!_overflowIndicator.hidden && NSPointInRect(localPoint, _overflowIndicator.frame)) {
    return _overflowIndicator;
  }

  if (!_thumbnailView.hidden && NSPointInRect(localPoint, _thumbnailView.frame)) {
    return self;
  }

  return [super hitTest:point];
}

#pragma mark - Popover

- (void)showImagePopover
{
  NSImage *image = _decodedImage;
  if (image == nil) {
    return;
  }

  NSSize imageSize = image.size;

  // Compute display size: fit within max bounds, but don't scale up tiny images
  CGFloat displayWidth = imageSize.width;
  CGFloat displayHeight = imageSize.height;

  CGFloat maxW = kPopoverMaxWidth - (kPopoverPadding * 2.0);
  CGFloat maxH = kPopoverMaxHeight - (kPopoverPadding * 2.0);

  if (displayWidth > maxW || displayHeight > maxH) {
    CGFloat scale = MIN(maxW / displayWidth, maxH / displayHeight);
    displayWidth *= scale;
    displayHeight *= scale;
  }

  NSImageView *imageView = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, displayWidth, displayHeight)];
  imageView.image = image;
  imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
  imageView.imageAlignment = NSImageAlignCenter;
  imageView.translatesAutoresizingMaskIntoConstraints = NO;

  NSView *containerView = [[NSView alloc]
    initWithFrame:NSMakeRect(0, 0, displayWidth + kPopoverPadding * 2.0, displayHeight + kPopoverPadding * 2.0)];
  [containerView addSubview:imageView];
  [NSLayoutConstraint activateConstraints:@[
    [imageView.leadingAnchor constraintEqualToAnchor:containerView.leadingAnchor constant:kPopoverPadding],
    [imageView.trailingAnchor constraintEqualToAnchor:containerView.trailingAnchor constant:-kPopoverPadding],
    [imageView.topAnchor constraintEqualToAnchor:containerView.topAnchor constant:kPopoverPadding],
    [imageView.bottomAnchor constraintEqualToAnchor:containerView.bottomAnchor constant:-kPopoverPadding],
    [imageView.widthAnchor constraintEqualToConstant:displayWidth],
    [imageView.heightAnchor constraintEqualToConstant:displayHeight],
  ]];

  NSViewController *contentVC = [[NSViewController alloc] init];
  contentVC.view = containerView;

  NSPopover *popover = [[NSPopover alloc] init];
  popover.contentViewController = contentVC;
  popover.contentSize = NSMakeSize(displayWidth + kPopoverPadding * 2.0, displayHeight + kPopoverPadding * 2.0);
  popover.behavior = NSPopoverBehaviorTransient;
  popover.animates = YES;

  [popover showRelativeToRect:self.bounds ofView:self preferredEdge:NSRectEdgeMaxY];
}

@end

#pragma mark - DEJImagePlugin

@implementation DEJImagePlugin

#pragma mark - Class Methods

+ (DEJImageFormat)imageFormatForBase64String:(NSString *)base64String
{
  if (base64String.length < kMinBase64Length) {
    return DEJImageFormatUnknown;
  }

  // Strip optional data URI prefix (e.g. "data:image/png;base64,")
  NSString *cleanString = base64String;
  NSRange commaRange = [base64String rangeOfString:@","];
  if (commaRange.location != NSNotFound && commaRange.location < 64) {
    cleanString = [base64String substringFromIndex:commaRange.location + 1];
  }

  // Decode just the first 16 bytes to check magic bytes
  NSString *prefix = [cleanString substringToIndex:MIN(cleanString.length, 24)];
  NSData *data = [[NSData alloc] initWithBase64EncodedString:prefix
                                                     options:NSDataBase64DecodingIgnoreUnknownCharacters];
  if (data == nil || data.length < 4) {
    return DEJImageFormatUnknown;
  }

  const uint8_t *bytes = (const uint8_t *)data.bytes;
  NSUInteger length = data.length;

  // PNG: 89 50 4E 47 (‰PNG)
  if (length >= 4 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
    return DEJImageFormatPNG;
  }

  // JPEG: FF D8 FF
  if (length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
    return DEJImageFormatJPEG;
  }

  // WebP: "RIFF" at offset 0 and "WEBP" at offset 8
  if (length >= 12 && bytes[0] == 'R' && bytes[1] == 'I' && bytes[2] == 'F' && bytes[3] == 'F' && bytes[8] == 'W' &&
      bytes[9] == 'E' && bytes[10] == 'B' && bytes[11] == 'P') {
    return DEJImageFormatWebP;
  }

  return DEJImageFormatUnknown;
}

+ (NSString *)nameForImageFormat:(DEJImageFormat)format
{
  switch (format) {
    case DEJImageFormatPNG:
      return @"PNG";
    case DEJImageFormatJPEG:
      return @"JPEG";
    case DEJImageFormatWebP:
      return @"WebP";
    case DEJImageFormatUnknown:
    default:
      return @"Image";
  }
}

#pragma mark - DEJTypePlugin Protocol

- (NSString *)pluginIdentifier
{
  return @"com.meta.visualjsoneditor.image";
}

- (NSString *)typeName
{
  return @"Image";
}

- (NSInteger)underlyingJsonType
{
  return DEJNodeTypeString;
}

- (BOOL)canHandleValue:(id)value
{
  if (![value isKindOfClass:[NSString class]]) {
    return NO;
  }

  NSString *string = (NSString *)value;
  return [DEJImagePlugin imageFormatForBase64String:string] != DEJImageFormatUnknown;
}

- (nullable NSView *)editorViewForNode:(DEJNode *)node
{
  NSString *base64String = node.value;
  if (base64String == nil || ![base64String isKindOfClass:[NSString class]]) {
    return nil;
  }

  DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:base64String];
  if (format == DEJImageFormatUnknown) {
    return nil;
  }

  DEJImageEditorView *editorView = [[DEJImageEditorView alloc] initWithFrame:NSMakeRect(0, 0, 200, 22)];
  [editorView configureWithBase64String:base64String format:format];
  return editorView;
}

- (id)defaultValue
{
  return @"";
}

- (nullable id)parseFromString:(NSString *)string
{
  if ([DEJImagePlugin imageFormatForBase64String:string] != DEJImageFormatUnknown) {
    return string;
  }
  return nil;
}

- (NSString *)stringFromValue:(id)value
{
  return value;
}

- (NSString *)displayStringForValue:(id)value
{
  if ([value isKindOfClass:[NSString class]]) {
    DEJImageFormat format = [DEJImagePlugin imageFormatForBase64String:value];
    return [NSString stringWithFormat:@"[%@ Image]", [DEJImagePlugin nameForImageFormat:format]];
  }
  return @"[Image]";
}

- (nullable NSString *)typeIconSymbolName
{
  return @"photo";
}

- (nullable NSString *)validationErrorForValue:(id)value
{
  if ([self canHandleValue:value]) {
    return nil;
  }
  return @"Invalid base64-encoded image. Supported formats: PNG, JPEG, WebP.";
}

@end
