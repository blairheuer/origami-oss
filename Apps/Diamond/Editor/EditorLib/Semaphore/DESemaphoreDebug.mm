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

#import "DESemaphoreDebug.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasController.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorViewControllerInterface.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+Query.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreReader.h>
#import <EditorLib/DESemaphoreSerialization.h>
#import <EditorLib/DESemaphoreWriter.h>
#import <EditorLib/NSError+DESemaphoreWarning.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DEPatchModel+Mutations.h>

@implementation DESemaphoreDebug

+ (void)promptForSemaphoreWithEditorController:(id<DEEditorViewControllerInterface>)editorController
                currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                                  patchLibrary:(DEPatchLibrary *)patchLibrary
                                        device:(DEDeviceInfo *)device
{
  NSAlert *alert = [NSAlert alertWithMessageText:@"Process Semaphore"
                                   defaultButton:@"Process"
                                 alternateButton:@"Cancel"
                                     otherButton:nil
                       informativeTextWithFormat:@"Enter JSON encoded semaphore below to be processed."];

  NSTextField *input = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
  alert.accessoryView = input;

  NSInteger result = [alert runModal];
  if (result != NSAlertDefaultReturn) {
    return;
  }

  [input validateEditing];
  NSData *semaphoreJSON = [[input stringValue] dataUsingEncoding:NSUTF8StringEncoding];

  NSArray<NSDictionary<NSString *, id> *> *commands = [DESemaphoreSerialization commandsFromJSONData:semaphoreJSON
                                                                                         pasteSource:nil
                                                                                 versionNumberString:nil
                                                                                               stats:nil];

  if (!commands) {
    NSError *error =
      [NSError errorWithDomain:kDESemaphoreReaderErrorDomain
                          code:0
                      userInfo:@{NSLocalizedDescriptionKey : @"Unable to determine semaphore from provided input."}];
    dispatch_async(dispatch_get_main_queue(), ^{
      [[NSAlert alertWithError:error] beginSheetModalForWindow:editorController.view.window completionHandler:NULL];
    });
    return;
  }

  __weak __typeof(editorController) weakController = editorController;
  [DESemaphoreReader
          processSemaphore:commands
              patchLibrary:patchLibrary
                    device:device
    anchorCenterRootLayers:NO
         insertionPosition:CGPointZero
      useInsertionPosition:NO
    useScreensForArtboards:YES
        originForArtboards:editorController.modelController.suggestedPositionOfNewArtboard
                    source:DESemaphoreSourceUnknown
                  callback:^(DEInsertionModel *insertionModel,
                             NSArray<DEProspectiveResource *> *prospectiveResources,
                             NSArray<NSError *> *warnings,
                             NSError *semaphoreError) {
                    [weakController.modelController.resourceManager
                      resolveProspectiveResources:prospectiveResources
                                       completion:^(NSArray<DEResourceInfo *> *processedResources,
                                                    NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                                    NSArray<DEProspectiveResource *> *failures) {
                                         DECReportMustFixIfNotMainThread();

                                         __typeof(editorController) strongController = weakController;
                                         if (!strongController) {
                                           return;
                                         }

                                         if (semaphoreError) {
                                           [[NSAlert alertWithError:semaphoreError]
                                             beginSheetModalForWindow:strongController.view.window
                                                    completionHandler:NULL];
                                           return;
                                         }
                                         if (warnings) {
                                           [[NSError alertWithSemaphoreWarnings:warnings] runModal];
                                         }

                                         // Failed or no change to insertionModel, so nothing to do here.
                                         if (!insertionModel || failures.count > 0) {
                                           return;
                                         }

                                         // Combine insertion model with current insertion model for insertion.
                                         DEInsertionModel *combined = [insertionModel
                                           modelByMergingIntoParentInsertionModel:strongController
                                                                                    .currentContainerInsertionModel
                                                           insertInsideIfPossible:YES
                                                                       mainLookup:editorController.modelController
                                                                                    .mainLookup];

                                         // Add prospective resources into insertion model
                                         combined = [combined insertionModelWithResources:processedResources];

                                         [strongController.editor insertInsertionModel:combined];
                                       }];
                  }];
}

+ (void)copySemaphoreToPasteboardForFocus:(DEEditorFocus *)focus withSemaphoreWriter:(DESemaphoreWriter *)writer
{
  [writer
    semaphoreDictionaryForFocus:focus
              canvasStateFilter:nil
                     completion:^(NSDictionary *semaphore, NSError *error) {
                       // Make sure we got back a result before continuing.
                       if (semaphore == nil) {
                         NSBeep();
                         return;
                       }

                       NSData *semaphoreData = [NSJSONSerialization dataWithJSONObject:semaphore options:0 error:NULL];
                       if (semaphoreData == nil) {
                         NSBeep();
                         return;
                       }

                       NSString *semaphoreString = [[NSString alloc] initWithData:semaphoreData
                                                                         encoding:NSUTF8StringEncoding];

                       NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
                       [pasteboard declareTypes:@[ kDESemaphorePasteboardType, NSPasteboardTypeString ] owner:nil];
                       [pasteboard setString:semaphoreString forType:kDESemaphorePasteboardType];
                       [pasteboard setString:semaphoreString forType:NSPasteboardTypeString];
                     }];
}

@end
