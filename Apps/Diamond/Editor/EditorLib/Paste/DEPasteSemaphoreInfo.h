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

@class DEInsertionModel;
@class DEProspectiveResource;

@interface DEPasteSemaphoreInfo : NSObject

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

+ (instancetype)pasteInfoFromSemaphoreString:(NSString *)semaphoreString;

+ (instancetype)pasteInfoWithCommands:(NSArray *)commands
                             warnings:(NSArray *)warnings
                       insertionModel:(DEInsertionModel *)insertionModel
                 prospectiveResources:(NSArray<DEProspectiveResource *> *)prospectiveResources;

@property (nonatomic, readonly, copy) NSArray<NSDictionary<NSString *, id> *> *commands;
@property (nonatomic, readonly, copy) NSArray<NSError *> *warnings;
@property (nonatomic, readonly, copy) DEInsertionModel *insertionModel;
@property (nonatomic, readonly, copy) NSArray<DEProspectiveResource *> *prospectiveResources;
@property (nonatomic, readonly, copy) NSString *pasteSource;
@property (nonatomic, readonly, copy) NSString *versionNumberString;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *stats;

- (BOOL)isEqualToPasteSemaphoreInfo:(DEPasteSemaphoreInfo *)other;

@end
