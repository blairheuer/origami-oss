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

#import "DEDocumentInfoViewController.h"

#import <Common/DDocumentInfoModel.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentInfoView.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEDocumentInfoViewController () <DEDocumentInfoViewDelegate>
@end

@implementation DEDocumentInfoViewController {
  __weak DEDocument *_document;
  DEDocumentInfoView *_infoView;
}

- (instancetype)initWithDocument:(DEDocument *)document
{
  self = [super initWithNibName:nil bundle:nil];
  if (self) {
    _document = document;
    self.title = NSLocalizedString(@"Document Info", @"Title of the Origami Studio document information sheet");
  }
  return self;
}

- (void)loadView
{
  _infoView = [[DEDocumentInfoView alloc] initWithModel:_document.infoModel ?: [DDocumentInfoModel defaultInfoModel]
                                               delegate:self];
  self.view = _infoView;
  self.preferredContentSize = _infoView.fittingSize;
}

- (void)viewWillDisappear
{
  [super viewWillDisappear];
  [_infoView stopPlayback];
}

- (void)documentInfoViewDidFinish:(DEDocumentInfoView *)view
{
  DEDocument *document = _document;
  if (!document || ![view.window makeFirstResponder:nil]) {
    return;
  }
  if (NSURL *videoURL = view.chosenPreviewVideoURL) {
    NSError *error = nil;
    if (![document updatePreviewVideoURL:videoURL error:&error]) {
      if (error) {
        [self presentError:error
              modalForWindow:view.window
                    delegate:nil
          didPresentSelector:nullptr
                 contextInfo:nullptr];
      }
      return;
    }
  }
  DDocumentInfoModel *model = document.infoModel ?: [DDocumentInfoModel defaultInfoModel];
  DDocumentInfoModel *updatedModel = [view updatedModelFromModel:model];
  if (updatedModel != model) {
    document.infoModel = updatedModel;
  }
  [self dismissController:nil];
}

- (void)documentInfoViewDidCancel:(DEDocumentInfoView *)view
{
  [self dismissController:nil];
}

@end

NS_ASSUME_NONNULL_END
