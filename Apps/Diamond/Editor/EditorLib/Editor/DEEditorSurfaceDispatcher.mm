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

#import "DEEditorSurfaceDispatcher.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation DEEditorSurfaceDispatcher {
  NSArray<__kindof DEEditorSurfaceViewController *> *_surfaces;
}

static BOOL _validateSurfaces(NSArray<__kindof DEEditorSurfaceViewController *> *surfaces)
{
#if DEBUG
  NSCountedSet<__kindof DEEditorSurfaceViewController *> *countedSet = [[NSCountedSet alloc] initWithArray:surfaces];
  // Don't allow duplicate surfaces in the array nor surfaces that are type none.
  for (__kindof DEEditorSurfaceViewController *surface in countedSet) {
    if (surface.surfaceType == DEEditorSurfaceTypeNone || [countedSet countForObject:surface] > 1) {
      DECReportMustFixIfTrue(YES, @"Surfaces cannot be duplicated nor type none");
      return NO;
    }
  }
#endif
  return YES;
}

- (instancetype)initWithWithSurfaces:(NSArray<__kindof DEEditorSurfaceViewController *> *)surfaces
{
  self = [super init];
  if (!self || !_validateSurfaces(surfaces)) {
    return nil;
  }
  _surfaces = surfaces;
  return self;
}

+ (instancetype)dispatcherWithSurfaces:(NSArray<__kindof DEEditorSurfaceViewController *> *)surfaces
{
  return [[DEEditorSurfaceDispatcher alloc] initWithWithSurfaces:surfaces];
}

- (void)notifySurfaces:(void (^)(__kindof DEEditorSurfaceViewController *controller))action
           withContext:(nullable id)context
{
  for (__kindof DEEditorSurfaceViewController *surface in _surfaces) {
    if (_filter == NULL || !_filter(surface, context)) {
      action(surface);
    }
  }
}

@end
