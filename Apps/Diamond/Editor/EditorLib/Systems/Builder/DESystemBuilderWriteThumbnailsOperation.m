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

#import "DESystemBuilderWriteThumbnailsOperation.h"

#import <Cocoa/Cocoa.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DESystemMakerModel.h>

@implementation DESystemBuilderWriteThumbnailsOperation {
  NSURL *_thumbnailsURL;
}

- (instancetype)initWithTempURL:(NSURL *)tempURL
                  thumbnailPath:(NSString *)thumbnailPath
                     makerModel:(DESystemMakerModel *)makerModel
{
  self = [super initWithTempURL:tempURL makerModel:makerModel];
  if (!self) {
    return nil;
  }

  _thumbnailsURL = [[tempURL URLByAppendingPathComponent:thumbnailPath] copy];

  return self;
}

- (void)start
{
  [super start];

  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.executing = YES;
  NSString *stepName = NSLocalizedString(@"Exporting Thumbnails", nil);
  [self.delegate reportInformation:stepName logLevel:DESystemBuilderLogLevelIndeterminate];

  for (NSString *scaleName in self.model.info.thumbnailImagesByScale) {
    NSImage *const image = self.model.info.thumbnailImagesByScale[scaleName];
    NSData *const data = image.TIFFRepresentation;
    NSString *const fileName = [self.model.info thumbnailImageFileNameForScaleKey:scaleName];
    NSURL *const fileURL = [_thumbnailsURL URLByAppendingPathComponent:fileName];
    if (!fileURL) {
      DEReportMustFix(
        @"Could not construct URL for file with name: %@, and parent directory URL: %@", fileName, _thumbnailsURL);
      continue;
    }
    [data writeToURL:fileURL atomically:YES];
  }

  [self.delegate reportInformation:stepName logLevel:DESystemBuilderLogLevelSuccess];
  self.finished = YES;
}

@end
