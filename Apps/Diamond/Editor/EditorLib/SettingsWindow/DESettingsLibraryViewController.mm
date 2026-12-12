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

#import "DESettingsLibraryViewController.h"

#import <EditorLib/DEDocumentUpdater.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EditorLib/DESharedPatchLoader.h>
#import <LibraryPreferencePane/LibraryPreferencePane-Swift.h>
#import <diamond/foundation/defs.h>

static CGFloat const kDESettingsLibraryViewWidth = 620.;
static CGFloat const kDESettingsLibraryViewHeight = 432.;

@implementation DESettingsLibraryViewController {
  DEPreferencePackagesView *_libraryView;
  DEDocumentUpdater *_documentUpdater;
}

- (instancetype)init
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  self.title = NSLocalizedString(@"Components", @"Components preference pane title");
  _documentUpdater = [DEDocumentUpdater sharedInstance];

  return self;
}

- (void)loadView
{
  _libraryView = [DEPreferencePackagesView new];
  _libraryView.packageViewController =
    [[DEPreferencePackageViewController alloc] initWithLibrary:[DESharedPatchLibrary sharedLibrary]
                                                        loader:[DESharedPatchLoader sharedLoader]
                                                      delegate:self];
  _libraryView.frame = NSMakeRect(0, 0, kDESettingsLibraryViewWidth, kDESettingsLibraryViewHeight);
  self.view = _libraryView;
}

#pragma mark-- DEUpdateChecker

- (BOOL)needsUpdateWithLibraryPath:(NSURL *)libraryPath
{
  NSError *error = nil;
  const BOOL needsUpdate = [_documentUpdater needsUpdateWithLibraryPath:libraryPath error:&error];
  if (error) {
    return NO;
  }
  return needsUpdate;
}

- (void)update:(NSURL *)libraryPath completionHandler:(void (^)(BOOL))completionHandler
{
  [_libraryView showLoadingState];

  auto __weak weakSelf = self;

  if (libraryPath.path) {
    [_documentUpdater update:libraryPath.path
           completionHandler:^(NSError *_Nullable error) {
             if (auto strongSelf = weakSelf) {
               if (error) {
                 NSAlert *alert = [NSAlert alertWithError:error];
                 alert.alertStyle = NSAlertStyleCritical;

                 // Setup a text view in a scroll view to show the actual error.
                 if (NSString *errorString = error.description; errorString.length) {
                   NSTextView *const textView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 280, CGFLOAT_MAX)];
                   textView.font = [NSFont monospacedSystemFontOfSize:10 weight:NSFontWeightThin];
                   textView.editable = NO;
                   textView.selectable = YES;
                   textView.string = error.description;
                   [textView sizeToFit];

                   NSScrollView *const scrollView =
                     [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 280, MIN(100, textView.frame.size.height))];
                   scrollView.documentView = textView;

                   alert.accessoryView = scrollView;
                 }

                 if (strongSelf.view.window) {
                   [alert beginSheetModalForWindow:strongSelf.view.window completionHandler:nil];
                 }
               }
               [strongSelf->_libraryView hideLoadingState];
               completionHandler(YES);
             }
           }];
  } else {
    completionHandler(NO);
  }
}

- (void)openLocalLibraries
{
  [_libraryView openLocalLibraries];
}

@end
