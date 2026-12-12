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

#import <Foundation/Foundation.h>

@class DEDeviceInfo;
@class DEEditorFocus;
@class DEInsertionModel;
@class DEPatchLibrary;
@class DESemaphoreWriter;
@protocol DEEditorViewControllerInterface;

@interface DESemaphoreDebug : NSObject

/**
 * Prompts for the raw entry of semaphore to process.
 */
+ (void)promptForSemaphoreWithEditorController:(id<DEEditorViewControllerInterface>)editorController
                currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                                  patchLibrary:(DEPatchLibrary *)patchLibrary
                                        device:(DEDeviceInfo *)device;

/**
 * Copies semaphore for the specified layers to the pasteboard.
 */
+ (void)copySemaphoreToPasteboardForFocus:(DEEditorFocus *)focus withSemaphoreWriter:(DESemaphoreWriter *)writer;

@end
