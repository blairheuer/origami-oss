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

#import "DEInspectorMediaUtils.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <Model/DEResourceInfo+Utils.h>
#import <Utils/NSArray+DAdditions.h>

namespace diamond::inspector {
BOOL handleDrag(id<NSDraggingInfo> draggingInfo,
                NSArray<NSString *> *validExtensions,
                BOOL (^onValidURL)(NSURL *fileURL))
{
  // See if we have usable files here (we only want the first file
  NSString *firstFile = nil;
  NSArray *files = [draggingInfo.draggingPasteboard propertyListForType:NSFilenamesPboardType];
  NSArray *fileTypes = validExtensions;
  // If there are files
  if (files) {
    firstFile = [files objectsPassingTest:^(NSString *path, NSUInteger idx, BOOL *stop) {
                  return [fileTypes containsObject:[path.pathExtension lowercaseString]];
                }].firstObject;
  } else {
    NSURL *temporaryDirectory = [NSURL fileURLWithPath:NSTemporaryDirectory()];
    NSArray *promised = [draggingInfo namesOfPromisedFilesDroppedAtDestination:temporaryDirectory];
    if (promised) {
      firstFile = [promised mapObjects:^(NSString *name, NSUInteger idx, BOOL *stop) {
                    if ([fileTypes containsObject:[name.pathExtension lowercaseString]]) {
                      // If the promised file was not written when we asked for the file name, then we do not know
                      // when it will be available. We need to add logic to track this path instead, but for now,
                      // we will just ignore the drop to avoid crashing elsewhere.
                      NSString *result = [[temporaryDirectory URLByAppendingPathComponent:name] path];
                      if ([[NSFileManager defaultManager] fileExistsAtPath:result]) {
                        return result;
                      }
                    }
                    return (NSString *)nil;
                  }].firstObject;
    }
  }

  if (firstFile && onValidURL) {
    onValidURL([NSURL fileURLWithPath:firstFile]);
    return YES;
  }
  return NO;
}

void handlePaste(NSArray<NSString *> *contentTypes,
                 NSArray<NSString *> *fileTypes,
                 void (^onFile)(NSURL *fileURL, DEResourceInfo *_Nullable sourceResourceInfo),
                 void (^onData)(NSData *pasteboardData, NSString *type, DEResourceInfo *_Nullable sourceResourceInfo))
{
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  NSArray<NSPasteboardType> *types = pasteboard.types;

  // Grab the sourceResourceInfo from the pasteboard, if present.
  auto sourceResourceInfo = [DEResourceInfo readResourceInfosFromPasteboard:pasteboard].firstObject;

  // First, look through all the content types we support and see if any are a pasted type that we
  // support. We do this by going through content types because they are ranked by preference!
  if (types.count) {
    for (NSString *contentType in contentTypes) {
      if ([types containsObject:contentType]) {
        // Handle as image data
        if (onData) {
          onData([pasteboard dataForType:contentType], contentType, sourceResourceInfo);
        }
        return;
      }
    }
  }

  // Second, look through the pasted types for any that are file types that we support, since
  // we won't catch these from looking through the content types.
  if (fileTypes.count) {
    for (NSPasteboardType type in types) {
      if ([type isEqualToString:UTTypeFileURL.identifier]) {
        // Handle the file case (provided we support this file type)
        NSString *file = [pasteboard stringForType:type];
        if ([fileTypes containsObject:[file.pathExtension lowercaseString]]) {
          if (onFile) {
            onFile([NSURL URLWithString:file], sourceResourceInfo);
          }
          return;
        }
      }
    }
  }
}
} // namespace diamond::inspector
