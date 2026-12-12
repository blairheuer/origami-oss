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
#import <EditorLib/DEEditorWindowChild.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEEditorWindow : NSWindow

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, copy) NSArray<id<DEEditorWindowChild>> *editorWindowChildren;

// macOS tries to remove our child window when we duplicate a document
// this is because it's adding our viewer window to some fake window that does animation of duplicating
// and when that window goes away it doesn't give us a chance to re-attach to our window
// so prevent removing child windows (Viewer) until we are being deallocated
@property (nonatomic, assign) BOOL shouldRemoveChildWindows;

@property (nonatomic, assign) BOOL interfaceHidden;

@end

NS_ASSUME_NONNULL_END
