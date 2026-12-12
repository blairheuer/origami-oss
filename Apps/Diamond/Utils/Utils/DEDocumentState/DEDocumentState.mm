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

#import "DEDocumentState.h"

#import <DEReportObjC/DEReportObjC.h>

@class DEDocument;

// This class is a centralized place to track the logging state of every opened document
// with _openedDocuments
@implementation DEDocumentState {
  DEDocument *_currDocument;
  NSMutableDictionary<NSString *, DEDocumentActivityStats *> *_openedDocuments;
}

+ (instancetype)sharedInstance
{
  static DEDocumentState *sharedInstance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [DEDocumentState new];
  });
  return sharedInstance;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _openedDocuments = [NSMutableDictionary new];

  return self;
}

- (DEDocumentActivityStats *)getOrCreateActivityStatsForDocument:(NSString *)documentID
{
  if (documentID.length == 0) {
    DEReportMustFix(@"No identifier for document to track activity stats.");
    return nil;
  }

  DEDocumentActivityStats *stats = [DEDocumentState sharedInstance]->_openedDocuments[documentID];

  if (!stats) {
    stats = [DEDocumentActivityStats new];
    _openedDocuments[documentID] = stats;
  }

  return stats;
}

- (void)removeDocumentFromOpenedDocumentsWithDocumentId:(NSString *)documentID
{
  if (documentID.length == 0) {
    DEReportMustFix(@"No identifier for document to remove activity stats.");
    return;
  }

  [_openedDocuments removeObjectForKey:documentID];
}

@end
