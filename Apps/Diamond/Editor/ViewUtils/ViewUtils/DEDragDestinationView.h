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

#import <Utils/DDefines.h>
#import <ViewUtils/DEZoomingPanView.h>

@interface DEDragDestinationView : DEZoomingPanView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

// Subclasses should return YES to accept drag and dropped files inside of folders.
+ (BOOL)acceptsDraggedFolders;
// Subclasses that accept dragged folders should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedFilesInFolders:(NSArray *)folderPaths atPoint:(NSPoint)point;

+ (NSArray *)acceptedImageTypes;
// Subclasses should return YES to accept drag and dropped image files.
+ (BOOL)acceptsDraggedImages;
// Subclasses that accept dragged images should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedImages:(NSArray *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedVideoTypes;
// Subclasses should return YES to accept drag and dropped video files.
+ (BOOL)acceptsDraggedVideos;
// Subclasses that accept dragged video should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedVideos:(NSArray *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedSoundTypes;
// Subclasses should return YES to accept drag and dropped sound files.
+ (BOOL)acceptsDraggedSounds;
// Subclasses that accept dragged sound files should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedSounds:(NSArray *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedDataTypes;
// Subclasses should return YES to accept drag and dropped JSON / CSV / Text files
+ (BOOL)acceptsDraggedDataFiles;
// Subclasses that accept dragged data should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedDataFile:(NSArray<NSString *> *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedScriptTypes;
// Subclasses should return YES to accept drag and dropped JavaScript files
+ (BOOL)acceptsDraggedScripts;
// Subclasses that accept dragged scripts should implement this to import the scripts on a successful drag and drop.
- (void)acceptDraggedScript:(NSArray *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedPasteboardDataTypes;
// Subclasses should return YES to accept drag and dropped Pasteboard data.
+ (BOOL)acceptsDraggedPasteboardData;
// Subclasses that accept dragged data should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedPasteboardData:(NSPasteboard *)pasteboard atPoint:(NSPoint)point;

+ (NSArray *)acceptedKeyframesTypes;
// Subclasses should return YES to accept drag and dropped Keyframes data.
+ (BOOL)acceptsDraggedKeyframes;
// Subclasses that accept dragged Keyframes should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedKeyframes:(NSArray<NSString *> *)filesToImport atPoint:(NSPoint)point;

+ (NSArray *)acceptedLottieAnimations;
// Subclasses should return YES to accept drag and dropped Lottie Animations.
+ (BOOL)acceptsDraggedLottieAnimations;
// Subclasses that accept dragged Lottie Animations should implement this to import the files on a successful drag and drop.
- (void)acceptDraggedLottieAnimations:(NSArray<NSString *> *)filesToImport atPoint:(NSPoint)point;

@end
