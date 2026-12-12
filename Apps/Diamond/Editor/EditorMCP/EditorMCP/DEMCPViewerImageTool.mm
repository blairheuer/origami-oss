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

#import "DEMCPViewerImageTool.h"

#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPSetPausedTool.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Renderer/DROffscreenRendererImage.h>
#import <Renderer/DRRenderer.h>
#import <RendererBase/DRImage.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSData *_Nullable _PNGData(CGImageRef image)
{
  NSMutableData *const data = [NSMutableData data];
  CGImageDestinationRef const destination = CGImageDestinationCreateWithData(
    (__bridge CFMutableDataRef)data, (__bridge CFStringRef)UTTypePNG.identifier, 1, NULL);
  if (!destination) {
    return nil;
  }
  CGImageDestinationAddImage(destination, image, NULL);
  const bool finished = CGImageDestinationFinalize(destination);
  CFRelease(destination);
  return finished ? data : nil;
}

static DEMCPToolResult *
_result(DRImage *_Nullable image, NSString *sessionIdentifier, CGFloat scale, NSString *_Nullable path)
{
  CGImageRef const pixels = image.CGImage;
  NSData *const PNG = pixels ? _PNGData(pixels) : nil;
  if (!pixels || !PNG) {
    return [DEMCPToolResult errorWithMessage:@"The Viewer has nothing to show yet."];
  }
  NSMutableDictionary<NSString *, id> *const result = [@{
    @"document" : sessionIdentifier,
    @"width" : @(CGImageGetWidth(pixels)),
    @"height" : @(CGImageGetHeight(pixels)),
    @"scale" : @(scale),
  } mutableCopy];
  if (NSString *const file = path) {
    NSError *error = nil;
    if (![PNG writeToFile:file options:NSDataWritingAtomic error:&error]) {
      return [DEMCPToolResult
        errorWithMessage:[NSString stringWithFormat:@"Could not write %@: %@", file, error.localizedDescription]];
    }
    result[@"path"] = file;
  }
  return [DEMCPToolResult successWithJSONObject:result PNGImage:PNG];
}

@implementation DEMCPViewerImageTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"viewer_image";
}

- (NSString *)toolDescription
{
  return @"Returns a picture of what the Viewer shows now, composited as on screen.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"scale" : @ {@"type" : @"number", @"description" : @"Pixels per point; the device's by default."},
      @"path" : @ {@"type" : @"string", @"description" : @"Also write the PNG to this file."},
    },
    @"required" : @[ @"document" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."]);
    return;
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the "
                                                                   @"open documents.",
                                                                   sessionIdentifier]]);
    return;
  }
  id<DEEditorControllerInterface> const window =
    DESafeCastToProtocol(document.modelController.editor.delegate, DEEditorControllerInterface);
  DRRenderer *const renderer = window.viewerRenderer;
  if (!renderer) {
    DESafeCallBlock(completion,
                    [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Document %@ has no Viewer yet.",
                                                                                 sessionIdentifier]]);
    return;
  }
  if ([DEMCPPauseState(window)[@"pausedBy"] isEqual:@"background"]) {
    DESafeCallBlock(completion,
                    [DEMCPToolResult errorWithMessage:@"The Viewer is paused while its window isn't on screen, so the "
                                                      @"picture would be out of date. Call set_paused with `paused: "
                                                      @"false`, then try again."]);
    return;
  }
  NSNumber *const requestedScale = DESafeNumber(arguments[@"scale"]);
  const CGFloat scale = requestedScale.doubleValue > 0 ? requestedScale.doubleValue : renderer.screenScale;
  NSString *const path = DESafeString(arguments[@"path"]);
  [DROffscreenRendererImage imageOfRenderer:renderer
                                      scale:scale
                                 completion:^(DRImage *_Nullable image) {
                                   DESafeCallBlock(completion, _result(image, sessionIdentifier, scale, path));
                                 }];
}

@end

NS_ASSUME_NONNULL_END
