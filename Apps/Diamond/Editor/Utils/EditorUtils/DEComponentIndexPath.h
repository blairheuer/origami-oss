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

#import <EditorUtils/DEEditorDefines.h>

@interface DEComponentIndexPath : NSObject <NSCopying>

+ (instancetype)patch:(DEIdentifier)patch;

+ (instancetype)responder:(DEEditorResponder)responder
                    patch:(DEIdentifier)patch
                     port:(DEIdentifier)port
                  isInput:(BOOL)isInput;

+ (instancetype)responder:(DEEditorResponder)responder
                    patch:(DEIdentifier)patch
                     port:(DEIdentifier)port
                  subport:(NSUInteger)subport
                  isInput:(BOOL)isInput;

@property (nonatomic, readonly) DEEditorResponder responder;
@property (nonatomic, readonly) DEIdentifier patch;
@property (nonatomic, readonly) DEIdentifier port;
@property (nonatomic, readonly) NSUInteger subport;
@property (nonatomic, readonly) BOOL isInput;

@end
