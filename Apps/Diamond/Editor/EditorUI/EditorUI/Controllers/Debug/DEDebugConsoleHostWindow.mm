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

#import "DEDebugConsoleHostWindow.h"

#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEModelController.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DETabBarViewController.h>
#import <ViewerEditorLib/DEFloatingViewerController.h>

#import "DEDebugConsoleViewController.h"
#import "DEEditorViewController.h"

@interface DEDebugConsoleHostWindow () <DEDocumentControllerDocumentObserver>
@end

@implementation DEDebugConsoleHostWindow {
  __weak DETabBarViewController *_tabBarController;
}

- (instancetype)init
{
  DETabBarViewController *const contentController =
    [[DETabBarViewController alloc] initWithDelegate:nil style:DETabBarStyleContentTranslucency];
  if (!(self = [DEDebugConsoleHostWindow windowWithContentViewController:contentController])) {
    return nil;
  }
  const CGSize contentSize = {800, 600};
  self.styleMask =
    NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable;
  [self setContentSize:contentSize];
  [self center];
  // Call this here to ensure the content view controller is sized properly before we add child tabs
  // This ensures that any logic on viewWillAppear/didAppear for the child view controllers works as intended
  [self layoutIfNeeded];
  // This is weak as it will be retained by ourself as the window
  _tabBarController = contentController;
  [self _addGlobalConsole];
  // Add consoles for all current documents
  for (DEDocument *document in [DEDocumentController sharedDocumentController].documents) {
    // If the document has fully loaded then add a console here otherwise we'll get notified when it's ready
    if ([self _editorViewControllerForDocument:document].documentFullyLoaded) {
      [self _addConsoleForDocument:document];
    }
  }
  // Observe changes to documents going forward
  [[DEDocumentController sharedDocumentController] addDocumentObserver:self];
  // Add an observer for documents being loaded so we can add a console after they're ready
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(documentFinishedLoading:)
                                               name:DEDocumentDidFinishLoadingNotification
                                             object:nil];
  return self;
}

- (void)dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)acceptsFirstResponder
{
  return YES;
}

- (void)keyDown:(NSEvent *)event
{
  // We handle key down here if the command has mounted a custom view
  const BOOL controlDown = (event.modifierFlags & NSEventModifierFlagControl) != 0;
  if (controlDown && event.keyCode == 8 /* c */) {
    // Notify that ctrl+c has been pressed, this can terminate the current command
    DDebugConsoleViewController *const controller =
      DESafeCastToClass(_tabBarController.currentTabViewController, DDebugConsoleViewController);
    [controller terminateCurrentCommand];
  }
}

- (DEEditorViewController *)_editorViewControllerForDocument:(DEDocument *)document
{
  return DESafeCastToClass(document.windowControllers.firstObject.contentViewController, DEEditorViewController);
}

- (void)_addGlobalConsole
{
  [self _addConsoleForDocument:nil];
}

- (void)_addConsoleForDocument:(DEDocument *)document
{
  if (document) {
    DEEditorViewController *const editorController = [self _editorViewControllerForDocument:document];
    DDebugConsoleViewController *const console =
      [[DDebugConsoleViewController alloc] initWithDocument:document
                                           editorController:editorController
                                           viewerController:editorController.floatingViewerController.viewerController];
    console.title = document.displayName;
    [_tabBarController addTabViewController:console];
  } else {
    // Global console
    DDebugConsoleViewController *const console = [[DDebugConsoleViewController alloc] initAsGlobalContext];
    console.title = NSLocalizedString(
      @"Global", @"Title of the global console that can execute commands that don't read document state");
    [_tabBarController addTabViewController:console];
  }
}

#pragma mark - DEDocumentControllerDocumentObserver

- (void)documentFinishedLoading:(NSNotification *)notification
{
  [self _addConsoleForDocument:notification.object];
}

- (void)documentController:(DEDocumentController *)controller didAddDocument:(DEDocument *)document
{
  // We no-op here, because the document might not be ready yet and instead we rely on the DEDocumentDidFinishLoadingNotification
}

- (void)documentController:(DEDocumentController *)controller didRemoveDocument:(DEDocument *)document
{
  // Remove document console window
  [_tabBarController removeFirstTabViewControllerPassingTest:^BOOL(DDebugConsoleViewController *const viewController) {
    return viewController.document == document;
  }];
}

@end
