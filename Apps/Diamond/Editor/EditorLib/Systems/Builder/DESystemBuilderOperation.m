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

#import "DESystemBuilderOperation.h"

#import <KiteJSONValidator/KiteJSONValidator.h>

#import "DESystemMakerModel.h"

@implementation DESystemBuilderOperation

// Synthesize so we get setters
@synthesize executing = _executing;
@synthesize finished = _finished;

- (instancetype)initWithTempURL:(NSURL *)tempURL makerModel:(DESystemMakerModel *)makerModel
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _tempURL = [tempURL copy];
  _model = [makerModel copy];

  return self;
}

- (BOOL)isAsynchronous
{
  return YES;
}

- (void)setExecuting:(BOOL)executing
{
  if (_executing == executing) {
    return;
  }

  [self willChangeValueForKey:@"isExecuting"];
  _executing = executing;
  [self didChangeValueForKey:@"isExecuting"];
}

- (BOOL)isExecuting
{
  return _executing;
}

- (void)setFinished:(BOOL)finished
{
  if (_finished == finished) {
    return;
  }

  [self willChangeValueForKey:@"isFinished"];
  _finished = finished;
  [self didChangeValueForKey:@"isFinished"];
}

- (BOOL)isFinished
{
  return _finished;
}

+ (BOOL)validateJSON:(id)json withSchema:(NSString *)schemaFileName
{
  NSURL *schemaBundlesPath = [[NSBundle bundleForClass:self.class] URLForResource:@"Schemas" withExtension:nil];
  NSData *schemaData = [NSData dataWithContentsOfURL:[schemaBundlesPath URLByAppendingPathComponent:schemaFileName]
                                             options:NSDataReadingMappedIfSafe
                                               error:nil];
  return [[KiteJSONValidator alloc] validateJSONInstance:json withSchemaData:schemaData validateRootSchema:NO];
}

@end
