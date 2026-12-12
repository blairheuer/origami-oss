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

#import <Deeplinking/DDeeplinkingAlertViewController.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DPixelcloudFileURLResolver;

@interface DCompositionDownloadController : NSObject

/* This app will respond to URL schemes. It can either be a full URL which assumes https:
 origami-file://example.com/path/to/composition.origami
 origami-public://example.com/path/to/composition.origami


 or, it can use url encoded parameters to encode the url
 origami-file://downloadURL?url={encoded URL where the file is stored}
 origami-public://downloadURL?url={encoded URL where the file is stored}
 e.g.:   origami-file://downloadURL?url=https%3A%2F%2Fexample.com%2Fcomposition.origami
 An instance of this class must be initialized by passing a URL with the above format to the initializer.

 Pixelcloud frame and asset links are resolved by `pixelcloudFileURLResolver`; without one, they fail.
 */
+ (instancetype)startDownloadWithURL:(NSURL *)url
                  folderForComposition:(NSURL *)folder
                         finalFileName:(nullable NSString *)finalFileName
        downloadSourceIsAlreadyTrusted:(BOOL)downloadSourceIsAlreadyTrusted
             pixelcloudFileURLResolver:(nullable id<DPixelcloudFileURLResolver>)pixelcloudFileURLResolver
  downloadCompletionHandlerOnMainQueue:(void (^)(NSURL *_Nullable fileLocation, NSError *_Nullable error))callback;

@end

NS_ASSUME_NONNULL_END
