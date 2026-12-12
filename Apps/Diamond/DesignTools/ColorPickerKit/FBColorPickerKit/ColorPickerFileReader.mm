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

#import "ColorPickerFileReader.h"

#import <Foundation/Foundation.h>

#import "ColorPickerFileReaderDelegate.h"

NS_ASSUME_NONNULL_BEGIN

@interface ColorPickerFileReader ()
@property (nonatomic, copy) NSString *colorJsonString;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, weak) id<ColorPickerFileReaderDelegate> delegate;
@end

@implementation ColorPickerFileReader

- (void)dealloc
{
  [NSDistributedNotificationCenter.defaultCenter removeObserver:self];
}

- (instancetype)initWithDelegate:(id<ColorPickerFileReaderDelegate>)delegate
{
  self = [super init];
  self.delegate = delegate;
  return self;
}

+ (NSString *)defaultJSONPath
{
  static NSString *jsonPath = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSURL *applicationSupportDirectory = [[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory
                                                                                inDomains:NSUserDomainMask]
                                           .firstObject;

    jsonPath = [[[applicationSupportDirectory URLByAppendingPathComponent:@"Diamond"]
      URLByAppendingPathComponent:@"colors.json"] path];
  });
  return jsonPath;
}

- (NSString *)jsonString
{
  return _colorJsonString.length > 0 ? _colorJsonString : @"{}";
}

- (void)colorJSONDidUpdate:(NSNotification *)note
{
  NSString *json = note.userInfo[@"json"];
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
    [weakSelf loadData:json];
  });
}

- (void)startLoadingFile
{
  NSDistributedNotificationCenter *notifCenter = NSDistributedNotificationCenter.defaultCenter;
  [notifCenter removeObserver:self];

  [notifCenter addObserver:self
                  selector:@selector(colorJSONDidUpdate:)
                      name:@"com.facebook.diamond.colorkit.colorDidUpdate"
                    object:nil];
  [self loadFile];
}

- (void)loadData:(nullable NSString *)json
{
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^() {
    if (auto strongSelf = weakSelf) {
      strongSelf.colorJsonString = json;
      strongSelf.isLoading = false;
      [strongSelf.delegate colorPickerFileReader:strongSelf loadedJSON:json];
    }
  });
}

- (void)loadFile
{
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
    if (auto strongSelf = weakSelf) {
      NSError *error = nil;
      NSData *data = [NSData dataWithContentsOfFile:[self.class defaultJSONPath]
                                            options:NSDataReadingMappedIfSafe
                                              error:&error];
      NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
      [strongSelf loadData:json];
    }
  });
}

@end

NS_ASSUME_NONNULL_END
