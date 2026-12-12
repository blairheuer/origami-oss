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

NS_ASSUME_NONNULL_BEGIN

@class DEPixelcloudProject;

/**
 Protocol to read/write properties from the document editor state
 */
@protocol DEPixelcloudUploadDocumentProperties <NSObject>

- (NSArray<NSNumber *> *)selectedArtboardIdentifiers;

- (void)setSelectedArtboardIdentifiers:(NSArray<NSNumber *> *)selectedArtboardIdentifiers;

- (nullable NSString *)selectedTitle;

- (void)setTitle:(nullable NSString *)title;

- (nullable NSString *)defaultTitle;

- (nullable NSString *)selectedDescription;

- (void)setDescription:(nullable NSString *)description;

- (nullable NSArray<DEPixelcloudProject *> *)selectedProjects;

- (void)setProjects:(NSArray<DEPixelcloudProject *> *)projects;

- (nullable NSString *)pixelcloudVersionNotes;

- (void)setPixelcloudVersionNotes:(nullable NSString *)pixelcloudVersionNotes;

@end

NS_ASSUME_NONNULL_END
