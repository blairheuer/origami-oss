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

#import "DEEditorPixelcloudShareHost.h"

#import <EditorLib/DEAnalyticsWithPatchStatistics.h>
#import <EditorLib/DECanvasInterface.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentEditorState.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESpecKitFileGenerator.h>
#import <EditorUI/DEEditorViewController.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Search.h>
#import <PixelcloudCore/DEPixelcloudArtboard.h>
#import <PixelcloudCore/DEPixelcloudUploadResult.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEShareServiceController.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorPixelcloudShareHost {
  __weak DEEditorViewController *_editorController;
  __weak DEShareServiceController *_shareServiceController;
}

- (instancetype)initWithEditorController:(DEEditorViewController *)editorController
                  shareServiceController:(DEShareServiceController *)shareServiceController
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _editorController = editorController;
  _shareServiceController = shareServiceController;

  return self;
}

#pragma mark - DEPixelcloudShareHost

- (nullable NSWindow *)parentWindow
{
  return _editorController.view.window;
}

- (BOOL)isDocumentSaved
{
  return _editorController.document.fileURL != nil;
}

- (void)saveDocument
{
  [_editorController.document saveDocument:self];
}

- (nullable NSString *)documentIdentifier
{
  return _editorController.document.identifier;
}

- (nullable NSString *)prefilledShortCode
{
  return _editorController.document.prefilledPixelcloudCode;
}

- (NSArray<NSString *> *)tagsForSharing
{
  return [_editorController tagsForSharing] ?: @[];
}

- (void)prepareCompositionWithCompletion:(void (^)(NSURL *_Nullable compositionURL))completion
{
  DEShareServiceController *const shareServiceController = _shareServiceController;
  if (!shareServiceController) {
    completion(nil);
    return;
  }
  [shareServiceController prepareCompositionWithCompletion:completion];
}

- (NSArray<DEPixelcloudArtboard *> *)artboards
{
  DEEditorViewController *const editorController = _editorController;
  DERoot *const root = editorController.modelController.composition.root;
  NSArray<DECanvasStateModel *> *const states = editorController.modelController.composition.canvasStates;

  auto __weak weakEditorController = editorController;
  return [states map:^id(DECanvasStateModel *state) {
    // Find the patch backing this artboard so we can ensure we show the correct name
    DEPatchInstance *const cause = [root findPatchWithIdentifier:state.patchID];
    const DEIdentifier stateID = state.stateID;
    return [DEPixelcloudArtboard
      artboardWithIdentifier:stateID
                       title:cause.name ?: state.name
           previewImageBlock:^(void (^callback)(NSImage *_Nullable)) {
             callback([weakEditorController.canvasInterface previewImageForCanvasStateID:stateID]);
           }];
  }];
}

- (void)filesWithFileName:(NSString *)fileName
  selectedArtboardsAndStates:(nullable NSArray<NSNumber *> *)selectedArtboardsAndStates
                  completion:(void (^)(DEPixelcloudFiles *_Nullable files))completion
{
  DEEditorViewController *const editorController = _editorController;
  if (!editorController) {
    completion(nil);
    return;
  }
  [DESpecKitFileGenerator filesWithDesiredFileName:fileName
                        selectedArtboardsAndStates:selectedArtboardsAndStates
                                  editorController:editorController
                                          callback:completion];
}

- (void)uploadDidSucceedWithResult:(DEPixelcloudUploadResult *)result
{
  DEAnalyticsWithPatchStatistics *const analytics = _editorController.analyticsWithPatchStatistics;
  NSNumber *const artboards = result.artboardCount > 0 ? @(result.artboardCount) : nil;
  if (result.revisedPost) {
    [analytics trackPixelcloudRevisePostSucceeded:result.uploadType
                                          postURL:result.postURL
                                numberOfArtboards:artboards
                                       totalBytes:result.totalBytes
                                        totalTime:result.totalTime];
  } else {
    [analytics trackPixelcloudNewPostSucceeded:result.uploadType
                                       postURL:result.postURL
                              numberOfArboards:artboards
                                    totalBytes:result.totalBytes
                                     totalTime:result.totalTime];
  }
}

#pragma mark - DEPixelcloudUploadDocumentProperties

- (NSArray<NSNumber *> *)selectedArtboardIdentifiers
{
  return _editorController.documentEditorState.selectedArtboardsForPXUpload ?: @[];
}

- (void)setSelectedArtboardIdentifiers:(NSArray<NSNumber *> *)selectedArtboardIdentifiers
{
  DEDocumentEditorState *const editorState = _editorController.documentEditorState;
  editorState.selectedArtboardsForPXUpload = selectedArtboardIdentifiers;
  [editorState persist];
}

- (nullable NSString *)selectedTitle
{
  return _editorController.documentEditorState.uploadTitle;
}

- (void)setTitle:(nullable NSString *)title
{
  DEDocumentEditorState *const editorState = _editorController.documentEditorState;
  editorState.uploadTitle = title;
  [editorState persist];
}

- (nullable NSString *)defaultTitle
{
  return _editorController.documentEditorState.pixelcloudDefaultTitle;
}

- (nullable NSString *)selectedDescription
{
  return _editorController.documentEditorState.uploadDescription;
}

- (void)setDescription:(nullable NSString *)description
{
  DEDocumentEditorState *const editorState = _editorController.documentEditorState;
  editorState.uploadDescription = description;
  [editorState persist];
}

- (nullable NSArray<DEPixelcloudProject *> *)selectedProjects
{
  return _editorController.documentEditorState.uploadProjects;
}

- (void)setProjects:(NSArray<DEPixelcloudProject *> *)projects
{
  DEDocumentEditorState *const editorState = _editorController.documentEditorState;
  editorState.uploadProjects = projects;
  [editorState persist];
}

- (nullable NSString *)pixelcloudVersionNotes
{
  return _editorController.documentEditorState.pixelcloudVersionNotes;
}

- (void)setPixelcloudVersionNotes:(nullable NSString *)pixelcloudVersionNotes
{
  DEDocumentEditorState *const editorState = _editorController.documentEditorState;
  editorState.pixelcloudVersionNotes = pixelcloudVersionNotes;
  [editorState persist];
}

@end

NS_ASSUME_NONNULL_END
