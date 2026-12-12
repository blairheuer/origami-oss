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

#import "DESystemDocument.h"

#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EditorLib/DESharedPatchLoader.h>
#import <LibraryPreferencePane/LibraryPreferencePane-Swift.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>

@implementation DESystemDocument {
}

+ (BOOL)autosavesInPlace
{
  return YES;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  return self;
}

- (BOOL)readFromFileWrapper:(NSFileWrapper *)fileWrapper
                     ofType:(NSString *)typeName
                      error:(NSError *_Nullable __autoreleasing *)outError
{
  NSFileWrapper *componentsWrapper = fileWrapper.fileWrappers[DESystemFileMakerInfoFileName];
  if (!componentsWrapper) {
    return NO;
  }

  NSError *error = nil;
  NSDictionary *infoComponents = [NSJSONSerialization JSONObjectWithData:componentsWrapper.regularFileContents
                                                                 options:0
                                                                   error:&error];
  if (!infoComponents || error) {
    return NO;
  }

  // TODO: What triggers this?
  const BOOL isANewSystem = [[DESharedPatchLibrary sharedLibrary] addLocalSourceWithBaseURL:self.fileURL];
  [[DESharedPatchLoader sharedLoader] loadSystemDocumentAtURL:self.fileURL completion:nil];

  NSString *systemName = infoComponents[DESystemFileModelNameKey];
  if (systemName.length != 0) {
    systemName = [NSString stringWithFormat:@"\"%@\"", systemName];
  } else {
    systemName = NSLocalizedString(
      @"The System", @"A generic name when for any strange reason a Legacy Origamy system doesn't have name.");
  }

  if (isANewSystem) {
    [self alertForNewSystemAddedWithName:systemName];
  } else {
    if (NSString *const systemIdentifier = infoComponents[DESystemFileModelSystemKey]) {
      [self alertForExistingSystemWithName:systemName andSystemIdentifier:systemIdentifier];
    } else {
      return NO;
    }
  }

  return YES;
}

- (void)alertForNewSystemAddedWithName:(NSString *)systemName
{
  NSAlert *alert = [NSAlert new];
  alert.messageText = NSLocalizedString(
    @"System Added",
    @"Title for message when opening a legacy Origami System document directly and it hasn't been installed");
  alert.informativeText = [NSString
    stringWithFormat:NSLocalizedString(
                       @"%@ has successfully been added to Origami.",
                       @"when opening a legacy Origami System document directly and it hasn't been installed"),
                     systemName];
  [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title that dismisses a successful System import alert")];
  [alert runModal];

  [[NSNotificationCenter defaultCenter] postNotificationName:NSNotification.DESystemUpdatedNotification object:nil];

  dispatch_async(dispatch_get_main_queue(), ^{
    [self close];
  });
}

- (void)alertForExistingSystemWithName:(NSString *)systemName andSystemIdentifier:(NSString *const)systemIdentifier
{
  NSAlert *alert = [NSAlert new];
  alert.messageText = NSLocalizedString(
    @"System Already Added",
    @"Title for message when opening a legacy Origami System document directly and it was already installed");
  alert.informativeText = [NSString
    stringWithFormat:NSLocalizedString(
                       @"%@ already exists in Origami. How do you wish to proceed?",
                       @"when opening a legacy Origami System document directly and it was already installed"),
                     systemName];
  [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title that cancels overwriting an existing System")];
  [alert addButtonWithTitle:NSLocalizedString(
                              @"Overwrite existing",
                              @"Button title for updating the existing systemwith a new version when importing")];
  const NSModalResponse response = [alert runModal];
  if (response == NSAlertSecondButtonReturn) {
    // Remove existing components.
    [[DESharedPatchLibrary sharedLibrary] removeLocalSourceWithBaseURL:self.fileURL];
    [[DEPatchLibrary sharedLibrary] unregisterExternalLibraryMainWithSystemIdentifier:systemIdentifier];

    // Add new ones.
    [[DESharedPatchLibrary sharedLibrary] addLocalSourceWithBaseURL:self.fileURL];
    [[DESharedPatchLoader sharedLoader] loadSystemDocumentAtURL:self.fileURL
                                                     completion:^(NSArray<NSError *> *_Nonnull errors) {
                                                       [[NSNotificationCenter defaultCenter]
                                                         postNotificationName:NSNotification.DESystemUpdatedNotification
                                                                       object:nil];
                                                     }];
  }

  dispatch_async(dispatch_get_main_queue(), ^{
    [self close];
  });
}

@end
