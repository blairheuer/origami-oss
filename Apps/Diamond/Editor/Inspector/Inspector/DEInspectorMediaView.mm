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

#import "DEInspectorMediaView.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/NSURL+ContentTypes.h>
#import <Inspector/DEInspectorColor.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"
#import "DEInspectorImageView.h"

using namespace diamond::inspector;
using namespace origami::ui::core;

@interface DEInspectorMediaView () <NSDraggingSource, NSFilePromiseProviderDelegate>
@end

@implementation DEInspectorMediaView {
  DEHairlineBorderView *_background;
  DEInspectorImageView *_imageView;
  NSTextField *_label;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 2;
  [self addSubview:_background];

  _imageView = [DEInspectorImageView new];
  _imageView.cornerRadius = 1;
  _imageView.borderColor = palette::wellBorder();
  [self addSubview:_imageView];

  _label = [[NSTextField alloc] initWithFrame:CGRectZero];
  _label.editable = NO;
  _label.selectable = NO;
  _label.bordered = NO;
  _label.drawsBackground = NO;
  _label.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
  _label.textColor = DEInspectorColor(38);
  _label.alignment = NSTextAlignmentCenter;
  _label.lineBreakMode = NSLineBreakByTruncatingTail;
  _label.stringValue = @"\u2026"; // Ellipsis
  [self addSubview:_label];

  return self;
}

- (void)setMixed:(BOOL)mixed
{
  _mixed = mixed;
  _label.hidden = !mixed;
  _imageView.showCheckerboardBackground = !mixed;

  if (mixed) {
    // Clear out our image
    _imageView.image = nil;
  }
  [self setNeedsLayout:YES];
}

#pragma mark - Properties

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  _background.backgroundColor = backgroundColor;
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

- (void)setImage:(NSImage *)image
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_imageView.image, image);
  _imageView.image = image;
  [self setNeedsLayout:YES];
}

- (NSImage *)image
{
  return _imageView.image;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = {22, INFINITY}};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  const CGRect imageViewFrame = CGRectInset(bounds, 3, 3);

  _background.frame = bounds;
  _imageView.frame = imageViewFrame;
  _label.frame = self.bounds;

  if (self.image) {
    const CGSize imageSize = self.image.size;

    // Work out how much the image is scaled by if we kCAGravityResizeAspect
    const CGFloat widthScale = CGRectGetWidth(imageViewFrame) / imageSize.width;
    const CGFloat heightScale = CGRectGetHeight(imageViewFrame) / imageSize.height;
    if (widthScale < 1 || heightScale < 1) { // The image would be scaled down.
      const CGFloat minScale = fmin(widthScale, heightScale);
      // Don't scale down too much, it'll look dumb.
      _imageView.contentsGravity = (minScale < 0.4) ? kCAGravityResizeAspectFill : kCAGravityResizeAspect;
    } else { // The image is smaller than the image view in both dimensions.
      _imageView.contentsGravity = kCAGravityResizeAspect;
    }
  }
}

#pragma mark - Focus Rings

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:2 yRadius:2] fill];
}

#pragma mark - Event Handling

- (BOOL)acceptsFirstResponder
{
  return self.enabled;
}

- (void)keyDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }

  if ([[event charactersIgnoringModifiers] isEqualToString:@" "]) {
    // HACK:
    [self sendActionsForControlEvent:DEControlEventValueChanged];
  } else {
    [self interpretKeyEvents:@[ event ]];
  }
}

/**
 -[NSResponder doCommandBySelector:] sends unimplemented selectors up the responder chain. This is not what we want.
 Similar to NSTextField/NSTextView, if we don't handle the selector we beep.
 */
- (void)doCommandBySelector:(SEL)selector
{
  if ([self respondsToSelector:selector]) {
    [super doCommandBySelector:selector];
  } else {
    NSBeep();
  }
}

- (void)cancelOperation:(id)sender
{
  [self.window makeFirstResponder:nil];
}

- (void)deleteBackward:(id)sender
{
  [self sendActionsForControlEvent:DEControlEventKeyDown];
}

- (void)deleteForward:(id)sender
{
  [self sendActionsForControlEvent:DEControlEventKeyDown];
}

- (void)paste:(id)sender
{
  [_delegate onPasteInMediaView:self];
}

- (void)copy:(id)sender
{
  // Write the image views image to our pasteboard, rather than letting this bubble up to the editor controller
  NSImage *image = self.image;
  if (image) {
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard writeObjects:@[ image ]];
    if (DEResourceInfo *sourceResourceInfo = [_delegate resourceInfoForCopyInMediaView:self]) {
      [DEResourceInfo writeResourceInfos:@[ sourceResourceInfo ] toPasteboard:pasteboard];
    }
  }
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

#pragma mark - Drag

- (void)mouseDragged:(NSEvent *)event
{
  DEResourceInfo *sourceResourceInfo = [_delegate resourceInfoForCopyInMediaView:self];
  if (!sourceResourceInfo) {
    return;
  }

  NSURL *sourceURL = [sourceResourceInfo URLForType:DEResourceInfoURLTypeFile];
  if (!sourceURL) {
    return;
  }

  NSString *fileType = [sourceURL UTTypeIdentifier];
  UTType *fileUTType = [UTType typeWithIdentifier:fileType];
  if (![fileUTType conformsToType:UTTypeData] || [fileUTType conformsToType:UTTypeDirectory]) {
    DEReportMustFix(@"Can only provide a file promise for file types that are Data or Directory.");
    return;
  }

  auto filePromise = [[NSFilePromiseProvider alloc] initWithFileType:fileType delegate:self];
  filePromise.userInfo = sourceResourceInfo;

  auto draggingItem = [[NSDraggingItem alloc] initWithPasteboardWriter:filePromise];
  [draggingItem setDraggingFrame:self.bounds contents:self.image];

  [self beginDraggingSessionWithItems:@[ draggingItem ] event:event source:self];
}

- (NSString *)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider fileNameForType:(NSString *)fileType
{
  DEResourceInfo *resource = DESafeCastToClass(filePromiseProvider.userInfo, DEResourceInfo);
  if (resource) {
    return resource.name;
  }
  return @"Untitled";
}

- (void)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider
          writePromiseToURL:(NSURL *)destURL
          completionHandler:(void (^)(NSError *errorOrNil))completionHandler
{
  DEResourceInfo *resource = DESafeCastToClass(filePromiseProvider.userInfo, DEResourceInfo);
  if (!resource) {
    return;
  }

  NSURL *sourceURL = [resource URLForType:DEResourceInfoURLTypeFile];
  NSError *err = nil;
  [[NSFileManager defaultManager] copyItemAtURL:sourceURL toURL:destURL error:&err];
  completionHandler(err);
}

- (NSDragOperation)draggingSession:(nonnull NSDraggingSession *)session
  sourceOperationMaskForDraggingContext:(NSDraggingContext)context
{
  return (context == NSDraggingContextOutsideApplication) ? NSDragOperationCopy : NSDragOperationNone;
}

#pragma mark -  Drop

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
  return _delegate ? [_delegate dragOperatorForMediaView:self] : NSDragOperationNone;
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
  return [_delegate mediaView:self onPerformDragOperation:sender];
}

@end
