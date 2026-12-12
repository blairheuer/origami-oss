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

@class DEPatchLibraryMain;

/**
 Represents a single row/item that an async section controller has provided to the picker.
 */
@protocol DEPatchPickerAsyncSectionItem <NSObject>

@property (nonatomic, readonly, strong) NSString *title;
@property (nullable, nonatomic, readonly, strong) NSString *subtitle;

/**
 An async item doesn't have to have a library main since the async controller is responsible for actioning when the
 item is selected and "insertion" happens (in the future the controller could configure what the insert button shows)
 but if an item *does* have a main, selecting it will change the previewed patch to be the main. If you do set this,
 it's recommended to use the patch insertion method on the pickerInterface as part of the async controller.
 */
@property (nullable, nonatomic, readonly, strong) DEPatchLibraryMain *main;

@end
