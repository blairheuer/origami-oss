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

#import "DEPasteSemaphoreInfo.h"

#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreSerialization.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Semaphore/Semaphore-Swift.h>

static const CGFloat kDEPasteSemaphoreInfoTimeoutSeconds = 15;

@implementation DEPasteSemaphoreInfo

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [self _pasteboardContainsSemaphorePromise:pasteboard] || [self _pasteboardContainsSemaphoreString:pasteboard];
}

+ (BOOL)_pasteboardContainsSemaphorePromise:(NSPasteboard *)pasteboard
{
  return [pasteboard availableTypeFromArray:@[ kDESemaphorePasteboardType ]] != nil;
}

+ (BOOL)_pasteboardContainsSemaphoreString:(NSPasteboard *)pasteboard
{
  NSString *semaphoreString = [pasteboard stringForType:NSPasteboardTypeString];
  NSData *jsonData = [semaphoreString dataUsingEncoding:NSUTF8StringEncoding];
  if (!jsonData) {
    return NO;
  }

  // Quick preliminary check: semaphore documents must have required fields
  // This avoids calling DESemaphoreDocument.createWithData on obviously non-semaphore JSON
  // which reduces false positive error logging from other JSON formats (like Copilot Edit JSON)
  NSError *jsonError = nil;
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:&jsonError];
  if (!jsonObject || jsonError) {
    return NO;
  }

  // Semaphore documents are always dictionaries with required fields
  if (![jsonObject isKindOfClass:[NSDictionary class]]) {
    return NO;
  }

  NSDictionary *jsonDict = (NSDictionary *)jsonObject;

  // Check for semaphore-required fields: version, layers, and images are all _Nonnull
  if (!jsonDict[@"version"] || !jsonDict[@"layers"] || !jsonDict[@"images"]) {
    return NO;
  }

  // Now that we've verified semaphore-specific structure, try the full semaphore parsing
  return [DESemaphoreDocument createWithData:jsonData] != nil;
}

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  // Prefer semaphore promise (external plugin) over string (internal plugin) in external.
  if ([self _pasteboardContainsSemaphorePromise:pasteboard]) {
    return [self _pasteInfoFromPasteboardPromise:pasteboard];
  } else if ([self _pasteboardContainsSemaphoreString:pasteboard]) {
    return [self _pasteInfoFromPasteboardString:pasteboard];
  }
  return nil;
}

+ (instancetype)_pasteInfoFromPasteboardPromise:(NSPasteboard *)pasteboard
{
  // Sketch may put semaphore into the pasteboard with a promise, so this may call out to Sketch to get
  // the contents of the paste. If this fails, we will be locked for 2 minutes for the paste promise to
  // time out. Instead we'll dispatch to another queue and wait for the signal with a shorter timeout.
  __block NSData *jsonData;

  dispatch_semaphore_t await = dispatch_semaphore_create(0);
  dispatch_queue_t pasteQueue =
    dispatch_queue_create("com.facebook.semaphore.pastequeue",
                          dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
  dispatch_async(pasteQueue, ^{
    // I know this looks like clowntown, but for some reason on 10.13, pasting from a process that returns pasteboard results using NSPasteboardItemDataProvider doesn't populate the pasteboard contents until a second request for the pasteboard data is queried. So if the jsonData is still nil after the first request, we request it again.
    jsonData = [pasteboard dataForType:kDESemaphorePasteboardType];
    if (jsonData == nil) {
      jsonData = [pasteboard dataForType:kDESemaphorePasteboardType];
    }
    dispatch_semaphore_signal(await);
  });

  dispatch_time_t timeout =
    dispatch_time(DISPATCH_TIME_NOW, kDEPasteSemaphoreInfoTimeoutSeconds * 1000 * NSEC_PER_MSEC);
  if (dispatch_semaphore_wait(await, timeout) != 0) {
    return nil;
  }

  return [self _pasteInfoFromJSONData:jsonData];
}

+ (instancetype)_pasteInfoFromPasteboardString:(NSPasteboard *)pasteboard
{
  NSString *semaphoreString = [pasteboard stringForType:NSPasteboardTypeString];
  return [self pasteInfoFromSemaphoreString:semaphoreString];
}

+ (instancetype)pasteInfoFromSemaphoreString:(NSString *)semaphoreString
{
  NSData *semaphoreJSON = [semaphoreString dataUsingEncoding:NSUTF8StringEncoding];
  return [self _pasteInfoFromJSONData:semaphoreJSON];
}

+ (instancetype)_pasteInfoFromJSONData:(NSData *)jsonData
{
  if (!jsonData) {
    return nil;
  }

  NSString *pasteSource = nil;
  NSString *versionNumberString = nil;
  NSDictionary<NSString *, id> *stats = nil;
  NSArray<NSDictionary<NSString *, id> *> *commands =
    [DESemaphoreSerialization commandsFromJSONData:jsonData
                                       pasteSource:&pasteSource
                               versionNumberString:&versionNumberString
                                             stats:&stats];
  if (!commands) {
    return nil;
  }

  DEPasteSemaphoreInfo *info = [DEPasteSemaphoreInfo new];
  if (!info) {
    return nil;
  }

  info->_commands = commands;
  info->_pasteSource = pasteSource;
  info->_versionNumberString = versionNumberString;
  info->_stats = stats;

  return info;
}

+ (instancetype)pasteInfoWithCommands:(NSArray *)commands
                             warnings:(NSArray *)warnings
                       insertionModel:(DEInsertionModel *)insertionModel
                 prospectiveResources:(NSArray<DEProspectiveResource *> *)prospectiveResources
{
  DEPasteSemaphoreInfo *info = [DEPasteSemaphoreInfo new];
  if (!info) {
    return nil;
  }

  info->_commands = [commands copy];
  info->_warnings = [warnings copy];
  info->_insertionModel = [insertionModel copy];
  info->_prospectiveResources = [prospectiveResources copy];

  return info;
}

#pragma mark -

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _commands.hash ^ _warnings.hash ^ _insertionModel.hash ^ _prospectiveResources.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPasteSemaphoreInfo:object];
}

- (BOOL)isEqualToPasteSemaphoreInfo:(DEPasteSemaphoreInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_commands == other->_commands || [_commands isEqualToArray:other->_commands]) &&
    (_warnings == other->_warnings || [_warnings isEqualToArray:other->_warnings]) &&
    (_insertionModel == other->_insertionModel || [_insertionModel isEqualToInsertionModel:other->_insertionModel]) &&
    (_prospectiveResources == other->_prospectiveResources ||
     [_prospectiveResources isEqualToArray:other->_prospectiveResources]);
}

@end
