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

#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DYFormConstants.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This helps to create a container with a title and a child.
 The container can change properties based on titlePosition and style.
 The container won't have a size set, this should be set by the callsite as that knows how the layout should appear.
 */
D_EXTERN DYContainer *DYMakeFormRowFieldContainer(NSString *title,
                                                  DYFormRowFieldTitlePosition titlePosition,
                                                  DYFormRowFieldStyle style,
                                                  DYNode *content);

NS_ASSUME_NONNULL_END
