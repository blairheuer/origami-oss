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

#import "DEDocumentEditorState.h"

#import <sys/xattr.h>

#import <EditorLib/DEDocument.h>
#import <PixelcloudCore/DEPixelcloud.h>
#import <Utils/DFileExtendedAttributes.h>
#import <Utils/NSURL+ApplicationSupport.h>

static NSString *const kDEDocumentEditorStateExtendedAttributesDomain = @"state";

static NSString *const kDEDocumentEditorStateKeyVersion = @"version";
static NSString *const kDEDocumentEditorStateKeyCanvasGraphRatio = @"canvasGraphRatio";
static NSString *const kDEDocumentEditorStateKeyWasGraphShowing = @"wasGraphShowing";
static NSString *const kDEDocumentEditorStateKeySelectedArtboardsForPXUpload = @"pxSelectedArtboards";
static NSString *const kDEDocumentEditorStateKeyViewerWindowShown = @"viewerWindowShown";

static NSString *const kDEDocumentEditorStateTitleForPXUpload = @"pxTitle";
static NSString *const kDEDocumentEditorStateDescriptionForPXUpload = @"pxDescription";
static NSString *const kDEDocumentEditorStateProjectsForPXUpload = @"pxProjects";
static NSString *const kDEDocumentEditorStatePixelcloudVersionNotesForPXUpload = @"pxPixelcloudVersionNotes";

static NSString *const kDEDocumentEditorStateExpandedSectionIdentifiers = @"expandedSectionIdentifiers";

static NSString *const kDEDocumentEditorStateKeyLayerListSplitViewState = @"layerListSplitViewState";
static NSString *const kDEDocumentEditorStateKeyEditorSplitViewState = @"editorSplitViewState";

// Bump if you ever need to handle logic differently.
static const NSInteger kDEDocumentEditorStateVersion = 2;

@implementation DEDocumentEditorState {
  __weak DEDocument *_document;
  NSUInteger _version;
}

#pragma mark - Lifecycle

+ (instancetype)newWithDocument:(DEDocument *)document
{
  DEDocumentEditorState *state = [[self alloc] init];
  if (!state) {
    return nil;
  }

  state->_document = document;

  [state restore];

  return state;
}

#pragma mark - Load/Save

- (BOOL)wasRestored
{
  return _version > 0;
}

- (DFileExtendedAttributes *)xattr
{
  return [DFileExtendedAttributes newWithFileURL:_document.fileURL
                                          domain:kDEDocumentEditorStateExtendedAttributesDomain];
}

- (void)restore
{
  auto *const xattr = self.xattr;

  _version = [xattr readNSIntegerFromKey:kDEDocumentEditorStateKeyVersion defaultValue:0];

  _canvasGraphRatio = [xattr readOptionalCGFloatFromKey:kDEDocumentEditorStateKeyCanvasGraphRatio];
  _wasGraphShowing = [xattr readBoolFromKey:kDEDocumentEditorStateKeyWasGraphShowing defaultValue:NO];

  _expandedSectionIdentifiers =
    [xattr readNSArrayFromKey:kDEDocumentEditorStateExpandedSectionIdentifiers defaultValue:@[]] ?: @[];

  _viewerWindowShown = [xattr readBoolFromKey:kDEDocumentEditorStateKeyViewerWindowShown defaultValue:YES];

  if (DEPixelcloud.provider) {
    _selectedArtboardsForPXUpload =
      [xattr readNSArrayFromKey:kDEDocumentEditorStateKeySelectedArtboardsForPXUpload defaultValue:nil] ?: @[];

    _uploadTitle = [xattr readNSStringFromKey:kDEDocumentEditorStateTitleForPXUpload defaultValue:nil];
    _uploadDescription = [xattr readNSStringFromKey:kDEDocumentEditorStateDescriptionForPXUpload defaultValue:nil];
    _uploadProjects = [xattr readNSArrayFromKey:kDEDocumentEditorStateProjectsForPXUpload defaultValue:nil];
    _pixelcloudVersionNotes = [xattr readNSStringFromKey:kDEDocumentEditorStatePixelcloudVersionNotesForPXUpload
                                            defaultValue:nil];
  }
}

- (void)persist
{
  auto *const xattr = self.xattr;

  // NOTE: Write the current version, not the read version, so we know what version was written.
  [xattr writeNSIntegerToKey:kDEDocumentEditorStateKeyVersion value:kDEDocumentEditorStateVersion];

  [xattr writeOptionalCGFloatToKey:kDEDocumentEditorStateKeyCanvasGraphRatio value:_canvasGraphRatio];
  [xattr writeBoolToKey:kDEDocumentEditorStateKeyWasGraphShowing value:_wasGraphShowing];

  [xattr writeNSArrayToKey:kDEDocumentEditorStateExpandedSectionIdentifiers value:_expandedSectionIdentifiers];

  [xattr writeBoolToKey:kDEDocumentEditorStateKeyViewerWindowShown value:_viewerWindowShown];

  if (DEPixelcloud.provider) {
    [xattr writeNSArrayToKey:kDEDocumentEditorStateKeySelectedArtboardsForPXUpload value:_selectedArtboardsForPXUpload];

    [xattr writeNSStringToKey:kDEDocumentEditorStateTitleForPXUpload value:_uploadTitle ?: @""];
    [xattr writeNSStringToKey:kDEDocumentEditorStateDescriptionForPXUpload value:_uploadDescription ?: @""];
    [xattr writeNSArrayToKey:kDEDocumentEditorStateProjectsForPXUpload value:_uploadProjects ?: @[]];
    [xattr writeNSStringToKey:kDEDocumentEditorStatePixelcloudVersionNotesForPXUpload
                        value:_pixelcloudVersionNotes ?: @""];
  }
}

- (NSString *)pixelcloudDefaultTitle
{
  return _document.isDraft ? nil : [_document.displayName stringByDeletingPathExtension];
}

@end
