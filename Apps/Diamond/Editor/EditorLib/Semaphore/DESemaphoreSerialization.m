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

#import "DESemaphoreSerialization.h"

#import <EditorLib/DESemaphoreConstants.h>
#import <Semaphore/Semaphore-Swift.h>

@implementation DESemaphoreSerialization

+ (NSArray<NSDictionary<NSString *, id> *> *)commandsFromJSONData:(NSData *)jsonData
                                                      pasteSource:(NSString **)pasteSourceOut
                                              versionNumberString:(NSString **)versionNumberStringOut
                                                            stats:(NSDictionary **)statsOut
{
  NSArray<NSDictionary<NSString *, id> *> *commands = nil;
  DESemaphoreDocument *doc = [DESemaphoreDocument createWithData:jsonData];

  if (!doc) {
    if ([NSJSONSerialization isValidJSONObject:jsonData]) {
      // JSON but not semaphore doc, so assume it is array of commands, which is what we want.
      // TODO: Any JSON array on the pasteboard is assumed to be semaphore. It will later crash when we try to use nonexistant keys or make assumptions about shapes
      commands = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
    } else {
      return nil; // it's invalid JSON
    }
  } else {
    // Dictionary, so assume it is the format where we got a dictionary with version/images/layers
    // and need to convert it to a series of commands.
    NSMutableArray<NSDictionary<NSString *, id> *> *mutableCommands = [NSMutableArray array];

    if (pasteSourceOut) {
      *pasteSourceOut = [doc.pasteSource copy];
    }
    if (versionNumberStringOut) {
      *versionNumberStringOut = [NSString stringWithFormat:@"%ld", doc.version];
    }
    if (statsOut && doc.stats) {
      *statsOut = @{
        @"duration" : doc.stats.duration.val ?: @-1,
        @"tool" : [doc.stats.tool copy],
        @"number_of_layers" : doc.stats.numberOfLayers.val ?: @-1,
        @"number_of_images" : doc.stats.numberOfImages.val ?: @-1,
      };
    }

    [mutableCommands addObject:@{
      @"operation" : @"initializeSemaphore",
      @"data" : @ {
        @"version" : @(doc.version),
        @"density" : doc.density.val ?: @0,
      },
    }];

    NSArray<DESemaphoreImage *> *images = doc.images;
    [images enumerateObjectsUsingBlock:^(DESemaphoreImage *imageData, NSUInteger idx, BOOL *stop) {
      [mutableCommands addObject:@ {
        @"operation" : @"addImage",
        @"data" : imageData,
      }];
    }];

    [doc.layers forEachWithLayerFunc:^(DESemaphoreLayer *_Nonnull layerData) {
      [mutableCommands addObject:@ {
        @"operation" : @"newLayer",
        @"data" : layerData,
      }];
    }];

    commands = [mutableCommands copy];
  }

  return commands;
}

// This is due to a compatibility issue with GlyphKit. GlyphKit returns an array of pure JSON commands
// instead of a JSON representation of semaphore (for some reason). So we are breaking that back down
// into the original semaphore JSON and deserializating it from a single code path (the above method).
// Replace layers operation is an unhandled case that need more jankiness.
+ (NSArray<NSDictionary<NSString *, id> *> *)pureJSONCommandsToValidatedCommands:(NSArray *)jsonCommands
                                                                     pasteSource:(NSString **)pasteSourceOut
                                                             versionNumberString:(NSString **)versionNumberStringOut
                                                                           stats:(NSDictionary **)statsOut
{
  NSMutableDictionary *semaphore = [NSMutableDictionary new];
  semaphore[@"images"] = [NSMutableArray new];
  semaphore[@"layers"] = [NSMutableArray new];
  NSMutableArray *replaceLayers = [NSMutableArray new];
  for (int i = 0; i < jsonCommands.count; ++i) {
    NSDictionary *command = jsonCommands[i];
    NSString *operation = command[@"operation"];
    if ([operation isEqualToString:@"initializeSemaphore"]) {
      [semaphore addEntriesFromDictionary:command[@"data"]];
    } else if ([operation isEqualToString:@"addImage"]) {
      [semaphore[@"images"] addObject:command[@"data"]];
    } else if ([operation isEqualToString:@"newLayer"]) {
      [semaphore[@"layers"] addObject:command[@"data"]];
    } else if ([operation isEqualToString:@"replaceLayer"]) {
      [replaceLayers addObject:@{
        @"operation" : operation,
        @"data" : [DESemaphoreLayer createWithData:[NSJSONSerialization dataWithJSONObject:command[@"data"]
                                                                                   options:0
                                                                                     error:nil]
                                         layerType:command[@"data"][@"type"]],
      }];
    }
  }
  NSData *dataForSemaphore = [NSJSONSerialization dataWithJSONObject:semaphore options:0 error:nil];
  NSArray<NSDictionary<NSString *, id> *> *commands =
    [DESemaphoreSerialization commandsFromJSONData:dataForSemaphore
                                       pasteSource:pasteSourceOut
                               versionNumberString:versionNumberStringOut
                                             stats:statsOut];

  return [commands arrayByAddingObjectsFromArray:replaceLayers];
}

@end
