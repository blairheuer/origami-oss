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

@class DEPatchPickerItemModelIdentifier;

/// This identifier can be used as an identifier for async sections,
/// which can be useful to know if a section is async or not at a later point in time.
D_EXTERN NSString *const DEPatchPickerAsyncSectionIdentifier;

/// Generates a patch picker identifier for this async section. This identifier can be used
/// as part of the patch picker item to represent the section itself.
D_EXTERN DEPatchPickerItemModelIdentifier *const DEMakeAsyncSectionIdentifier(NSString *title,
                                                                              NSString *_Nullable subtitle);

/// Flags this item as loading. This is handled internally by the infra to show a spinner when the section is loading
D_EXTERN DEPatchPickerItemModelIdentifier *const DEMakeAsyncSectionLoadingIdentifier(NSString *sectionIdentifier);

/// Checks if the passed in identifier is flagged as currently loading
D_EXTERN BOOL DEPatchPickerIsIdentifierLoading(DEPatchPickerItemModelIdentifier *identifier);
