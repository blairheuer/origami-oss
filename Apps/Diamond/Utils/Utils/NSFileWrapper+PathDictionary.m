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

#import "NSFileWrapper+PathDictionary.h"

@implementation NSFileWrapper (PathDictionary)

- (NSDictionary *)recursiveTransformToSerializedWithBaseURL:(NSURL *)baseURL
{
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  if (self.isDirectory) {
    for (NSFileWrapper *sub in self.fileWrappers.objectEnumerator) {
      [sub _recursiveTransformFileWrapperToPathsWithBaseURL:baseURL prefix:@"" intoDictionary:d loadGraph:YES];
    }
  }
  return [d copy];
}

- (NSDictionary *)recursiveTransformToPathsWithBaseURL:(NSURL *)baseURL
{
  NSMutableDictionary *d = [NSMutableDictionary dictionary];
  for (NSFileWrapper *sub in self.fileWrappers.objectEnumerator) {
    [sub _recursiveTransformFileWrapperToPathsWithBaseURL:baseURL prefix:@"" intoDictionary:d loadGraph:NO];
  }
  return [d copy];
}

- (void)_recursiveTransformFileWrapperToPathsWithBaseURL:(NSURL *)baseURL
                                                  prefix:(NSString *)prefix
                                          intoDictionary:(NSMutableDictionary *)d
                                               loadGraph:(BOOL)loadGraph
{
  if ([self isRegularFile]) {
    NSString *path = [prefix stringByAppendingPathComponent:self.filename];
    if (loadGraph && [self.filename isEqualToString:@"graph"]) {
      d[path] = [self regularFileContents];
    } else {
      d[path] = [[baseURL URLByAppendingPathComponent:path] path];
    }
  } else if ([self isDirectory]) {
    // Workaround for NSself quirk Resources/ vs resources/ in filesystem
    NSString *dirname = [self.filename lowercaseString];
    NSString *subPrefix = [prefix stringByAppendingPathComponent:dirname];

    for (NSString *name in self.fileWrappers) {
      NSFileWrapper *fw = self.fileWrappers[name];
      [fw _recursiveTransformFileWrapperToPathsWithBaseURL:baseURL
                                                    prefix:subPrefix
                                            intoDictionary:d
                                                 loadGraph:loadGraph];
    }
  }
}

@end
