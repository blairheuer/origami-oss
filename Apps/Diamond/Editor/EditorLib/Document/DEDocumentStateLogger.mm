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

#import "DEDocumentStateLogger.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocument+DEAnalytics.h>
#import <EditorLib/DEDocumentController.h>
#import <PixelcloudPreferences/DEPixelcloudPreferences.h>
#import <Utils/DEDocumentActivityStats.h>
#import <Utils/DEDocumentState.h>
#import <Utils/DESafeAccess.h>

static NSString *const kDEDocumentDidFinishLoadingNotification = @"com.facebook.diamond.document.didFinishLoading";

@interface DEDocumentStateLogger ()
@end

@implementation DEDocumentStateLogger {
  DEDocument *_currDocument;
}

+ (instancetype)sharedInstance
{
  static DEDocumentStateLogger *sharedInstance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [DEDocumentStateLogger new];
  });
  return sharedInstance;
}

- (void)handleApplicationWillFinishLaunching
{
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_windowDidBecomeMain:)
                                               name:NSWindowDidBecomeMainNotification
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_appWillResignActive:)
                                               name:NSApplicationWillResignActiveNotification
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_documentIsClosed:)
                                               name:DEDocumentIsClosed
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_documentIsSavedAs:)
                                               name:DEDocumentIsSavedAs
                                             object:nil];
}

- (void)handleApplicationWillTerminate
{
  [[NSNotificationCenter defaultCenter] removeObserver:self name:NSWindowDidBecomeMainNotification object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self name:NSApplicationWillResignActiveNotification object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self name:DEDocumentIsClosed object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self name:DEDocumentIsSavedAs object:nil];

  for (DEDocument *document in [[DEDocumentController sharedDocumentController] documents]) {
    [self _logIfDocumentIsClosed:document];
  }
}

- (NSTimeInterval)getTotalActiveTimeSpentUntilNowWithDocumentID:(NSString *)documentID
{
  return 0;

  if (documentID.length == 0) {
    DEReportMustFix(@"No identifier for document to track activity stats.");
    return 0;
  }

  DEDocumentActivityStats *const documentStats =
    [[DEDocumentState sharedInstance] getOrCreateActivityStatsForDocument:documentID];
  if (!documentStats) {
    DEReportWarning(@"Document must be in the opened documents list and have a valid document statistics");
    return 0;
  }

  return [documentStats getTotalActiveTimeSpentUntilNow];
}

#pragma mark - Private methods

- (void)_windowDidBecomeMain:(NSNotification *)notification
{
  // This method only gets called when a main window opens,
  // opening child window attached to the current main window won't trigger this method
  NSWindow *const window = DESafeCastToClass(notification.object, NSWindow);
  DEDocument *const nextDocument = DESafeCastToClass(window.windowController.document, DEDocument);

  [self _onNextDocumentActivate:nextDocument];
}

- (void)_documentDidFinishLoading:(NSNotification *)notification
{
  if (_currDocument) {
    [self _logDocumentActiveEventWithDocument:_currDocument];
  }
}

- (void)_appWillResignActive:(NSNotification *)notification
{
  [self _onNextDocumentActivate:nil];
}

- (void)_onNextDocumentActivate:(DEDocument *)nextDocument
{
  if (_currDocument == nextDocument) {
    return;
  }

  // If the current window is an active document, we log the active document as inactive.
  // Otherwise if the current window is not an active document (e.g. welcome window),  do nothing.
  if (_currDocument) {
    // Stop listening to the current loading document if the user opens a new window
    [[NSNotificationCenter defaultCenter] removeObserver:self
                                                    name:kDEDocumentDidFinishLoadingNotification
                                                  object:_currDocument];
    if (!_currDocument.isLoading) {
      [self _logDocumentInactiveEventWithDocument:_currDocument];
    }
  }

  if (nextDocument) {
    if (nextDocument.isLoading) {
      // Start listening to the new loading document and only log
      // composition_active event when the document is fully loaded.
      [[NSNotificationCenter defaultCenter] addObserver:self
                                               selector:@selector(_documentDidFinishLoading:)
                                                   name:kDEDocumentDidFinishLoadingNotification
                                                 object:nextDocument];
    } else {
      [self _logDocumentActiveEventWithDocument:nextDocument];
    }
  }

  _currDocument = nextDocument;
}

- (void)_logDocumentActiveEventWithDocument:(DEDocument *)document
{
  DEDocumentActivityStats *const documentStats =
    [[DEDocumentState sharedInstance] getOrCreateActivityStatsForDocument:document.identifier];
  NSTimeInterval inactiveTimeSpent = 0;

  [documentStats onDocumentActivateWithInactiveTimeSpent:&inactiveTimeSpent];
  [[DEFalcoAnalytics sharedAnalytics]
          logCompositionActive:document.analyticsVirtualDeviceName
                    documentId:document.identifier
            previousDocumentId:document.previousIdentifier
                pixelcloudCode:[DEPixelcloudPreferences shortCodeForFileIdentifier:document.identifier]
    prototypeInactiveTimeSpent:inactiveTimeSpent];
}

- (void)_logDocumentInactiveEventWithDocument:(DEDocument *)document
{
  DEDocumentActivityStats *const documentStats =
    [[DEDocumentState sharedInstance] getOrCreateActivityStatsForDocument:document.identifier];
  NSTimeInterval activeTimeSpent = 0;
  [documentStats onDocumentInactivateWithActiveTimeSpent:&activeTimeSpent lastInactiveTimeBeforeIdle:nil];

  [[DEFalcoAnalytics sharedAnalytics]
      logCompositionInactive:document.analyticsVirtualDeviceName
                  documentId:document.identifier
          previousDocumentId:document.previousIdentifier
              pixelcloudCode:[DEPixelcloudPreferences shortCodeForFileIdentifier:document.identifier]
    prototypeActiveTimeSpent:activeTimeSpent];
}

- (void)_documentIsClosed:(NSNotification *)notification
{
  DEDocument *const document = DESafeCastToClass(notification.object, DEDocument);
  [self _logIfDocumentIsClosed:document];
}

- (void)_logIfDocumentIsClosed:(DEDocument *)document
{
  if (document) {
    // Make sure document inactive event is logged before document closed event
    if (_currDocument == document) {
      [self _onNextDocumentActivate:nil];
    }

    [self _logDocumentClosedEventWithDocument:document];

    auto *const documentID = document.identifier;
    if (documentID.length == 0) {
      DEReportMustFix(@"No identifier for document to track activity stats.");
    } else {
      [[DEDocumentState sharedInstance] removeDocumentFromOpenedDocumentsWithDocumentId:documentID];
    }
  }
}

- (void)_logDocumentClosedEventWithDocument:(DEDocument *)document
{
  if (document.isLoading) {
    return;
  }

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.CompositionClosed
                                           userInfo:@{@"virtual_device_name" : document.analyticsVirtualDeviceName}];
  [[DEFalcoAnalytics sharedAnalytics]
    logCompositionClosed:document.analyticsVirtualDeviceName
              documentId:document.identifier
      previousDocumentId:document.previousIdentifier
          pixelcloudCode:[DEPixelcloudPreferences shortCodeForFileIdentifier:document.identifier]];
}

- (void)_documentIsSavedAs:(NSNotification *)notification
{
  DEDocument *const currDocument = _currDocument;
  DEDocument *const document = DESafeCastToClass(notification.object, DEDocument);
  [self _onNextDocumentActivate:document];

  if (!document) {
    [[DEDocumentState sharedInstance] removeDocumentFromOpenedDocumentsWithDocumentId:currDocument.identifier];
  }
}

@end
