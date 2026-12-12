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

#import "DESystemPromptLibrary.h"

#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSURL+ApplicationSupport.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kPromptFileExtension = @"md";

typedef NSString *_Nullable (^DESystemPromptSelectionGetter)(void);
typedef void (^DESystemPromptSelectionSetter)(NSString *name);

@implementation DESystemPromptLibrary {
  // Per-feature configuration so the same library backs both the JavaScript and
  // Shader prompt collections with independent directories and selection prefs.
  NSString *_subdirectory;
  NSString *_bundledResourceName;
  NSString *_defaultPromptName;
  DESystemPromptSelectionGetter _selectionGetter;
  DESystemPromptSelectionSetter _selectionSetter;

  NSURL *_systemPromptsDirectoryURL;
}

+ (instancetype)sharedLibrary
{
  static DESystemPromptLibrary *sharedLibrary;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedLibrary = [[self alloc] _initWithSubdirectory:@"SystemPrompts"
      bundledResourceName:@"Default"
      defaultPromptName:@"Default"
      selectionGetter:^NSString *_Nullable {
        return DEPreferences.selectedSystemPromptName;
      }
      selectionSetter:^(NSString *name) {
        DEPreferences.selectedSystemPromptName = name;
      }];
  });
  return sharedLibrary;
}

+ (instancetype)sharedShaderLibrary
{
  static DESystemPromptLibrary *sharedShaderLibrary;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedShaderLibrary = [[self alloc] _initWithSubdirectory:@"ShaderSystemPrompts"
      bundledResourceName:@"ShaderDefault"
      defaultPromptName:@"Default"
      selectionGetter:^NSString *_Nullable {
        return DEPreferences.selectedShaderSystemPromptName;
      }
      selectionSetter:^(NSString *name) {
        DEPreferences.selectedShaderSystemPromptName = name;
      }];
  });
  return sharedShaderLibrary;
}

- (instancetype)_initWithSubdirectory:(NSString *)subdirectory
                  bundledResourceName:(NSString *)bundledResourceName
                    defaultPromptName:(NSString *)defaultPromptName
                      selectionGetter:(DESystemPromptSelectionGetter)selectionGetter
                      selectionSetter:(DESystemPromptSelectionSetter)selectionSetter
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _subdirectory = [subdirectory copy];
  _bundledResourceName = [bundledResourceName copy];
  _defaultPromptName = [defaultPromptName copy];
  _selectionGetter = [selectionGetter copy];
  _selectionSetter = [selectionSetter copy];
  [self copyBundledDefaultIfNeeded];
  return self;
}

- (nullable NSURL *)findOrCreateSystemPromptsDirectoryWithError:(NSError **)errorPtr
{
  NSURL *directory = [NSURL origamiApplicationSupportSubdirectory:_subdirectory];
  if (!directory) {
    return nil;
  }

  NSError *error;
  BOOL ok = [[NSFileManager defaultManager] createDirectoryAtURL:directory
                                     withIntermediateDirectories:YES
                                                      attributes:nil
                                                           error:&error];
  if (!ok) {
    if (errorPtr) {
      *errorPtr = error;
    }
    return nil;
  }

  return directory;
}

- (nullable NSURL *)_systemPromptsDirectoryURL
{
  if (!_systemPromptsDirectoryURL) {
    _systemPromptsDirectoryURL = [self findOrCreateSystemPromptsDirectoryWithError:nil];
  }
  return _systemPromptsDirectoryURL;
}

- (nullable NSURL *)_bundledURLForResourceNamed:(NSString *)resourceName
{
  return [[NSBundle bundleForClass:self.class] URLForResource:resourceName withExtension:kPromptFileExtension];
}

- (nullable NSURL *)_bundledDefaultURL
{
  return [self _bundledURLForResourceNamed:_bundledResourceName];
}

- (nullable NSString *)_defaultPromptFilename
{
  return [_defaultPromptName stringByAppendingPathExtension:kPromptFileExtension];
}

- (void)copyBundledDefaultIfNeeded
{
  [self _copyBundledResourceNamed:_bundledResourceName asPromptNamed:_defaultPromptName];
}

- (void)addBundledPromptNamed:(NSString *)name
{
  [self _copyBundledResourceNamed:name asPromptNamed:name];
}

// Seeds a bundled prompt into the user-editable directory, leaving any existing
// copy untouched so designer edits are preserved. A missing bundled resource
// is silently skipped.
- (void)_copyBundledResourceNamed:(NSString *)resourceName asPromptNamed:(NSString *)promptName
{
  NSURL *directory = [self _systemPromptsDirectoryURL];
  NSString *filename = [promptName stringByAppendingPathExtension:kPromptFileExtension];
  NSURL *bundledURL = [self _bundledURLForResourceNamed:resourceName];
  if (!directory || filename.length == 0 || !bundledURL) {
    return;
  }

  NSURL *destinationURL = [directory URLByAppendingPathComponent:filename];
  if (!destinationURL) {
    return;
  }
  NSString *destinationPath = destinationURL.path;
  if (destinationPath.length == 0) {
    return;
  }
  if ([[NSFileManager defaultManager] fileExistsAtPath:destinationPath]) {
    return;
  }

  [[NSFileManager defaultManager] copyItemAtURL:bundledURL toURL:destinationURL error:nil];
}

- (void)restoreBundledDefault
{
  NSURL *directory = [self _systemPromptsDirectoryURL];
  NSString *filename = [self _defaultPromptFilename];
  NSURL *bundledURL = [self _bundledDefaultURL];
  if (!directory || filename.length == 0 || !bundledURL) {
    return;
  }

  NSURL *destinationURL = [directory URLByAppendingPathComponent:filename];
  if (!destinationURL) {
    return;
  }
  NSString *contents = [NSString stringWithContentsOfURL:bundledURL encoding:NSUTF8StringEncoding error:nil];
  if (contents) {
    [contents writeToURL:destinationURL atomically:YES encoding:NSUTF8StringEncoding error:nil];
  }
  self.selectedPromptName = _defaultPromptName;
}

- (NSArray<NSString *> *)availablePromptNames
{
  NSURL *directory = [self _systemPromptsDirectoryURL];
  if (!directory) {
    return @[];
  }

  NSArray<NSURL *> *contents =
    [[NSFileManager defaultManager] contentsOfDirectoryAtURL:directory
                                  includingPropertiesForKeys:nil
                                                     options:NSDirectoryEnumerationSkipsHiddenFiles
                                                       error:nil];
  if (!contents) {
    return @[];
  }

  NSMutableArray<NSString *> *names = [NSMutableArray array];
  for (NSURL *url in contents) {
    if ([[url pathExtension] isEqualToString:kPromptFileExtension]) {
      if (NSString *const filename = url.lastPathComponent) {
        [names addObject:[filename stringByDeletingPathExtension]];
      }
    }
  }
  [names sortUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
  return [names copy];
}

- (nullable NSString *)contentsOfPromptNamed:(NSString *)name error:(NSError **)errorPtr
{
  NSURL *directory = [self _systemPromptsDirectoryURL];
  NSString *filename = [name stringByAppendingPathExtension:kPromptFileExtension];
  if (!directory || filename.length == 0) {
    return nil;
  }

  NSURL *fileURL = [directory URLByAppendingPathComponent:filename];
  if (!fileURL) {
    return nil;
  }
  return [NSString stringWithContentsOfURL:fileURL encoding:NSUTF8StringEncoding error:errorPtr];
}

- (NSString *)selectedPromptName
{
  NSString *name = _selectionGetter();
  return name.length > 0 ? name : _defaultPromptName;
}

- (void)setSelectedPromptName:(NSString *)selectedPromptName
{
  _selectionSetter(selectedPromptName);
}

- (nullable NSString *)selectedPromptContents
{
  NSString *contents = [self contentsOfPromptNamed:self.selectedPromptName error:nil];
  if (contents) {
    return contents;
  }

  NSURL *bundledURL = [self _bundledDefaultURL];
  if (bundledURL) {
    return [NSString stringWithContentsOfURL:bundledURL encoding:NSUTF8StringEncoding error:nil];
  }

  return nil;
}

@end

NS_ASSUME_NONNULL_END
