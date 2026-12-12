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

#import "DEComponentPopoverViewDocumentationViewController.h"

#import <EditorLib/DEPatchInfoDescriptionWebView.h>
#import <EditorLib/DEPatchLibraryInfo.h>

@interface DEComponentPopoverViewDocumentationViewController () {
  DEPatchLibraryInfo *_libraryInfo;
  DEPatchLibrary *_library;
  DEPatchType _patchType;
  BOOL _imagesReadyForDisplay;
  BOOL _pixelcloudLinksReadyForDisplay;
  NSDictionary<NSString *, NSString *> *_pixelcloudURLs;

  DEPatchInfoDescriptionWebView *_descriptionView;
  DYNode *_descriptionViewNode;
}
@end

@implementation DEComponentPopoverViewDocumentationViewController
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithLibraryInfo:(DEPatchLibraryInfo *)info
                          patchType:(DEPatchType)patchType
                       patchLibrary:(DEPatchLibrary *)patchLibrary
              imagesReadyForDisplay:(BOOL)imagesReadyForDisplay
     pixelcloudLinksReadyForDisplay:(BOOL)pixelcloudLinksReadyForDisplay
                     pixelcloudURLs:(NSDictionary<NSString *, NSString *> *)pixelcloudURLs
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _libraryInfo = info;
  _patchType = patchType;
  _library = patchLibrary;
  _imagesReadyForDisplay = imagesReadyForDisplay;
  _pixelcloudLinksReadyForDisplay = pixelcloudLinksReadyForDisplay;
  _pixelcloudURLs = pixelcloudURLs;

  return self;
}

- (void)loadView
{
  [super loadView];
  self.view.frame = NSMakeRect(0, 0, 450, 300);
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  // Configure root container (provided by DYViewController)
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;

  _descriptionView = [DEPatchInfoDescriptionWebView new];
  _descriptionView.info = _libraryInfo;
  _descriptionView.patchType = _patchType;
  _descriptionView.patchLibrary = _library;
  _descriptionView.imagesReadyForDisplay = _imagesReadyForDisplay;
  _descriptionView.pixelcloudLinksReadyForDisplay = _pixelcloudLinksReadyForDisplay;
  _descriptionView.pixelcloudURLs = _pixelcloudURLs;
  _descriptionViewNode = [DYNode newWithView:(id<DYViewProtocol>)_descriptionView];
  _descriptionViewNode.size = [DYSize Same:DYDimension.Grow];
  [self.root addChild:_descriptionViewNode];
}

@end
