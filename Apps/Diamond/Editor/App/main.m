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

#import <Cocoa/Cocoa.h>

#import "DECLIHandler.h"

static BOOL isCLIMode(int argc, char **argv)
{
  for (int i = 1; i < argc; i++) {
    if (strcmp(argv[i], "--convert") == 0 || strcmp(argv[i], "--dump-prototypes") == 0 ||
        strcmp(argv[i], "--render-patches") == 0) {
      return YES;
    }
  }
  return NO;
}

int main(int argc, char **argv)
{
  @autoreleasepool {
    // Check for CLI mode before initializing AppKit
    if (isCLIMode(argc, argv)) {
      return DERunCLI(argc, argv);
    }

    return NSApplicationMain(argc, (const char **)argv);
  }
}
