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

#import <LayerHierarchyLib/DEInspectorTextRowControllers.h>

/**
 @abstract This class exposes internal views on text row controllers such that one can make views that are aligned in the same way they are (i.e. a custom text field left aligned with another text row).
 @discussion Do not use this to change properties on the internal views, that should be configured via the respective controller class.
 */
@class DEInspectorTextField;

@interface DEInspectorTextRowController (Layout)

@property (nonatomic, readonly, strong) DEInspectorTextField *textField;

@end
