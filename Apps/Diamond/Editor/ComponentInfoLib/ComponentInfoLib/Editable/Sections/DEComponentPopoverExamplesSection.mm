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

#import "DEComponentPopoverExamplesSection.h"

#import <AppKit/AppKit.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <ViewUtils/DEComponentDetailAction.h>

@implementation DEComponentPopoverExamplesSection {
  NSArray<DEPatchEditorDataLibraryInfoExample *> *_examples;
  NSString *_title;
  NSString *_defaultExampleName;
}

- (instancetype)initWithTitle:(NSString *)title
                     examples:(NSArray<DEPatchEditorDataLibraryInfoExample *> *)examples
           defaultExampleName:(NSString *)defaultExampleName
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _examples = examples;
  _title = title;
  _defaultExampleName = defaultExampleName;

  return self;
}

- (NSString *)sectionIdentifier
{
  return _title;
}

- (NSString *)sectionTitle
{
  return _title;
}

- (NSString *)defaultItemName
{
  return _defaultExampleName;
}

- (NSUInteger)numberOfRowsInSection
{
  return _examples.count;
}

- (id)representedObjectForRowAtIndex:(NSUInteger)index
{
  return _examples[index];
}

- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index
{
  return _examples[index].identifier;
}

- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index
{
  NSString *title = _examples[index].name;
  if (title.length) {
    return title;
  }

  return [NSString stringWithFormat:@"%@ #%lu", _defaultExampleName, (unsigned long)(index + 1)];
}

+ (NSString *)addExampleActionIdentifier
{
  return @"add-example";
}

+ (NSString *)deleteActionIdentifier
{
  return @"delete-example";
}

- (DEComponentDetailAction *)actionForSection
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.addExampleActionIdentifier
                                                  icon:[NSImage imageNamed:@"plus_circle"]
                                       showOnlyOnHover:YES];
}

- (DEComponentDetailAction *)actionForRowAtIndex:(NSUInteger)index
{
  return [DEComponentDetailAction actionWithIdentifier:self.class.deleteActionIdentifier
                                                  icon:[NSImage imageNamed:@"trash"]
                                       showOnlyOnHover:YES];
}

@end
