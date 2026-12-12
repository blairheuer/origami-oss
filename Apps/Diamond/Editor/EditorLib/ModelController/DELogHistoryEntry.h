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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@class DELogMessage;
@class DEPatchIndexPathModel;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DELogHistoryEntryKind) {
  /// Logged by a patch while the prototype runs (JavaScript console, warnings, errors).
  DELogHistoryEntryKindPatch,
  /// A click in the Viewer that hit a layer; the message's path is the layer's.
  DELogHistoryEntryKindViewerClick,
  /// Logged by Origami itself, such as a prototype restart.
  DELogHistoryEntryKindSystem,
};

/// A patch that responds when a layer is pressed: its layer input is set to that layer.
D_FINAL_CLASS
@interface DELogHandler : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath name:(NSString *)name NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly, strong) DEPatchIndexPathModel *patchPath;
@property (nonatomic, readonly, copy) NSString *name;
@end

/// The patch or layer that logged an entry, as the document was when the entry was recorded.
D_FINAL_CLASS
@interface DELogSource : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithName:(NSString *)name
                   prototype:(NSString *)prototype
                    handlers:(NSArray<DELogHandler *> *)handlers NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *prototype;
/// For a pressed layer, the patches that respond to it.
@property (nonatomic, readonly, copy) NSArray<DELogHandler *> *handlers;
@end

/// One line of a document's log history.
D_FINAL_CLASS
@interface DELogHistoryEntry : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSequence:(uint64_t)sequence
                            time:(NSTimeInterval)time
                        revision:(uint64_t)revision
                            kind:(DELogHistoryEntryKind)kind
                         message:(DELogMessage *)message
                          source:(nullable DELogSource *)source NS_DESIGNATED_INITIALIZER;

/// Starts at 1 and increases by one for every entry of the history.
@property (nonatomic, readonly, assign) uint64_t sequence;
/// Seconds since 1970 when the entry was recorded.
@property (nonatomic, readonly, assign) NSTimeInterval time;
/// The document's revision when the entry was recorded.
@property (nonatomic, readonly, assign) uint64_t revision;
@property (nonatomic, readonly, assign) DELogHistoryEntryKind kind;
@property (nonatomic, readonly, strong) DELogMessage *message;
/// Nil when the path leads nowhere, such as for Origami's own messages.
@property (nonatomic, readonly, strong, nullable) DELogSource *source;

@end

NS_ASSUME_NONNULL_END
