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

/**
 This model represents a connection dragging state. Editor surfaces can provide an instance of this model
 if they consider the connection to be over something valuable (e.g. the inspector can create bindings when connections
 are dragged over a particular port). Since we now support multiple selection we actually return an array of ports.
 */
@interface DEConnectionDraggingTarget : NSObject <NSCopying>

+ (instancetype)targetWithResponder:(DEEditorResponder)responder
                              ports:(NSArray<NSNumber * /* DEIdentifier */> *)ports
                              patch:(DEIdentifier)patch
                          component:(NSUInteger)component;

@property (nonatomic, readonly, assign) DEEditorResponder responder;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *ports;

/**
 This is just a convenience method to get the first port Id
 */
@property (nonatomic, readonly) DEIdentifier singleSelectionPort;

@property (nonatomic, readonly, assign) DEIdentifier patch;
@property (nonatomic, readonly, assign) NSUInteger component;

- (BOOL)isEqualToConnectionDraggingTarget:(DEConnectionDraggingTarget *)target;

@end
