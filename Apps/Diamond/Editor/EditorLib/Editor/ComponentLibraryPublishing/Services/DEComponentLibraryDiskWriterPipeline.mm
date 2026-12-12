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

#import "DEComponentLibraryDiskWriterPipeline.h"

#import <Common/DDocument.h>
#import <ComponentLibraryPipeline/DEComponentLibraryPipeline+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEComponentLibraryCreateOrigamiSystemFileOperation.h>
#import <EditorLib/DEComponentLibrarySaveOrigamiFileOperation.h>
#import <EditorLib/DEComponentPublishingSystemExporter.h>
#import <EditorLib/DEModelController.h>
#import <Utils/NSError+DEAdditions.h>

#import "DESystemDocument.h"

@implementation DEComponentLibraryDiskWriterPipeline {
  NSDocument *_currentOrigamiDocument;
  __weak DEModelController *_modelController;
  DEComponentPublishingSystemExporter *_systemExporter;

  DEComponentLibrarySaveOrigamiFileOperation *_saveCurrentOrigamiFileOperation;
  DEComponentLibraryCreateOrigamiSystemFileOperation *_createOrigamiSystemFileOperation;
}

+ (instancetype)pipelineWithCurrentDocument:(NSDocument *)currentOrigamiDocument
                            modelController:(DEModelController *)modelController
{
  DEComponentLibraryDiskWriterPipeline *const pipeline = [self new];
  pipeline->_currentOrigamiDocument = currentOrigamiDocument;
  pipeline->_modelController = modelController;

  pipeline.pipelineOperations = [pipeline _setupOperations];

  return pipeline;
}

#pragma mark - Pipeline operations

- (DEComponentLibraryDiskWriterResult *)readOutput
{
  DEComponentLibraryDiskWriterResult *result = [_createOrigamiSystemFileOperation readOutput];
  DEReportMustFixIfNil(
    result,
    @"The result was unexpectedly nil. Either the operations failed, or this was called too soon before the operation(s) could complete.");
  return result;
}

#pragma mark - Utils

- (NSArray<DEComponentLibraryOperation *> *)_setupOperations
{
  _saveCurrentOrigamiFileOperation =
    [[DEComponentLibrarySaveOrigamiFileOperation alloc] initWithDocument:_currentOrigamiDocument];

  _createOrigamiSystemFileOperation =
    [[DEComponentLibraryCreateOrigamiSystemFileOperation alloc] initWithDocumentURL:_currentOrigamiDocument.fileURL
                                                                    modelController:_modelController];
  [_createOrigamiSystemFileOperation addDependency:_saveCurrentOrigamiFileOperation];

  return @[ _saveCurrentOrigamiFileOperation, _createOrigamiSystemFileOperation ];
}

@end
