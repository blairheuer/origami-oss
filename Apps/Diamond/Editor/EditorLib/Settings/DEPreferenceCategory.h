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

D_EXTERN NSString *const DEPreferenceCategoryGeneral;
D_EXTERN NSString *const DEPreferenceCategoryCanvas;
D_EXTERN NSString *const DEPreferenceCategoryGraph;
D_EXTERN NSString *const DEPreferenceCategoryViewer;
D_EXTERN NSString *const DEPreferenceCategorySystems;
D_EXTERN NSString *const DEPreferenceCategoryExperiments;

@class DEEditablePreference;

/* Represents a set of preferences (grouped by section) that a preference pane should display */
@interface DEPreferenceCategory : NSObject

+ (instancetype)newWithPreferencesBySection:(NSDictionary<NSString *, NSArray<DEEditablePreference *> *> *)preferences;

- (NSArray<DEEditablePreference *> *)preferencesForSection:(NSString *)section;

@property (nonatomic, readonly, copy) NSArray<NSString *> *orderedSections;
@property (nonatomic, readonly, assign) BOOL hasSections;

@end
