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

static NSString *const DESystemFileMakerTextStyleFileName = @"textStyles.json";
static NSString *const DESystemFileMakerColorFileName = @"colors.json";
static NSString *const DESystemFileMakerInfoFileName = @"info.json";
static NSString *const DESystemFileMakerComponentFileName = @"components.json";
static NSString *const DESystemFileMakerPackageFileName = @"../package.json";

static NSString *const DESystemFileModelNameKey = @"name";
static NSString *const DESystemFileModelDescriptionKey = @"description";
static NSString *const DESystemFileModelAuthorKey = @"author";
static NSString *const DESystemFileModelVersionKey = @"version";
static NSString *const DESystemFileModelSystemKey = @"system";
static NSString *const DESystemFileModelLegacySystemIDKey = @"legacySystemID";
static NSString *const DESystemFileModelIconKey = @"icons";
static NSString *const DESystemFileModelThumbnailKey = @"thumbnails";

static NSString *const DESystemFolderIconsPath = @"icons";
static NSString *const DESystemFolderThumbnailsPath = @"thumbnails";
static NSString *const DESystemFolderPatchesPath = @"patches";

static NSString *const DESystemFileMakerLastSavedDirectoriesKey = @"DESystemFileMakerLastSavedDirectoriesKey";
