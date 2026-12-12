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

#import "DEResourceManagerDataProvider.h"

#import <Common/DDocument.h>
#import <Log/DLog.h>
#import <Model/DEResourceInfo.h>

@implementation DEResourceManagerDataProvider

- (NSURL *)documentURLFromResourcePath:(NSString *)path
                     expectedExtension:(NSString *)extension
                          resourcePath:(NSString **)outResourcePath
{
  // We are going to get a path that's relative to the document so we want to work out the document path from this.
  // E.g. we might get /Users/MyUser/Documents/MyPrototype.origami/resources/Paste 1.tiff
  // From this we need:
  // - 1: /Users/MyUser/Documents/MyPrototype.origami
  // - 2: resources/Paste 1.tiff
  //
  // This will allow us to grab the data out of the .origami zip document

  NSString *resourcesPath = @"resources";
  NSString *lookingFor = [[NSString stringWithFormat:@".%@", extension] stringByAppendingPathComponent:resourcesPath];

  NSRange foundRange = [path rangeOfString:lookingFor];
  if (foundRange.location != NSNotFound) {
    if (outResourcePath) {
      // Add 1 to remove path component (/)
      NSString *resourceName = [path substringFromIndex:foundRange.location + foundRange.length + 1];
      *outResourcePath = [resourcesPath stringByAppendingPathComponent:resourceName];
    }
    // Add 1 to remove path component (/)
    return
      [NSURL fileURLWithPath:[path substringWithRange:NSMakeRange(0,
                                                                  foundRange.location +
                                                                    (foundRange.length - (resourcesPath.length + 1)))]];
  }
  return nil;
}

- (NSInputStream *)inputStreamForFileAtPath:(NSString *)path info:(DEResourceInfo *)info
{
  if ([info.documentType isEqualToString:DOrigamiDocumentType]) {
    NSString *resourcePath;
    NSURL *docURL = [self documentURLFromResourcePath:path
                                    expectedExtension:DDocumentOrigamiExtension
                                         resourcePath:&resourcePath];
    if (docURL && resourcePath) {
      DDocument *document = [[DDocument alloc] initWithContentsOfURL:docURL fileType:DOrigamiDocumentType error:nil];
      NSInputStream *stream = [document inputStreamForFilename:resourcePath error:nil];
      if (stream) {
        return stream;
      } else {
        // Fallback to trying to grab off disk but log that this failed
        DLogDebug(@"Failed to get a stream for resource %@ in document %@", docURL, resourcePath);
      }
    } else {
      // Fallback to trying to grab off disk but log that this failed
      DLogDebug(@"Failed to get document path and resource path from %@", path);
    }
  }

  // Just grab the file off of disk as a sane fallback
  return [NSInputStream inputStreamWithFileAtPath:path];
}

@end
