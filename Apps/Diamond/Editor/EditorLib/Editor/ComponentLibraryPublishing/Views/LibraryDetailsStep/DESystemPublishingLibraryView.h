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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYContainerView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DESystemInfoDetailsModel;

@protocol DESystemPublishingLibraryViewDelegate;
@protocol DEExternalMediaCoordinator;

@interface DESystemPublishingLibraryView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithModel:(DESystemInfoDetailsModel *)detailsModel
           andMediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                   andDelegate:(id<DESystemPublishingLibraryViewDelegate>)delegate
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateWithDetails:(DESystemInfoDetailsModel *)detailsModel;

- (void)setVersionText:(NSString *)version;
- (void)toggleVersionWarningWithText:(nullable NSString *)warningText;

- (void)setIconImage:(NSImage *)image;
- (void)setThumbnailImage:(NSImage *)image;

@end

/**
 * @abstract Notifies the delegate of some change to the view
 *
 * @discussion Notifies the delegate when something important has changed in the view.
 * For example, whe the text in a textfield (author, version, release notes, etc.) has been updated,
 * the corresponding delegate function is called, to notify the delegate to update the model.
 */
@protocol DESystemPublishingLibraryViewDelegate <NSObject>

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
             didUpdatePreferredContentSize:(CGSize)size;

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                       didChangeSystemName:(NSString *)systemName;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                 didChangeSystemAuthorName:(NSString *)authorName;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                didChangeSystemDescription:(NSString *)systemDescription;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
          didEndEditingSystemVersionString:(NSString *)newSystemVersion;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
              didChangeSystemVersionString:(NSString *)newSystemVersion;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
               didChangeSystemReleaseNotes:(NSString *)systemReleaseNotes;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                   didChangeSystemKeywords:(NSArray<NSString *> *)systemKeywords;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
               didChangeSystemIconImageURL:(nullable NSURL *)iconImageURL;
- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
          didChangeSystemThumbnailImageURL:(nullable NSURL *)thumbnailImageURL;

@end

NS_ASSUME_NONNULL_END
