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

#import <Cocoa/Cocoa.h>
#import <ComponentLibraryPipeline/DEComponentLibraryPipeline.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryDiskWriterResult.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEModelController;

/**
 * @abstract Writes Origami system-file to disk
 *
 * @discussion Pipeline responsible for asynchronously creating a @c .origami-system file from
 * an existing @c .origami document. Using the @c DEModelController and
 * its @c DEComponentPublishingSystemInfoModel (which contains user-entered information from the publishing wizard), this pipeline generates the library at a local file destination on the machine.
 */
@interface DEComponentLibraryDiskWriterPipeline : DEComponentLibraryPipeline

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)pipelineWithCurrentDocument:(NSDocument *)currentOrigamiDocument
                            modelController:(DEModelController *)modelController;

/**
 * @abstract Successful output of the pipeline
 *
 * @discussion Use this to get the URL of the generated @c .origami-system file
 * Since the destination URL can be configured up-front, this output is known immediately after initialization.
 */
- (DEComponentLibraryDiskWriterResult *)readOutput;

@end

NS_ASSUME_NONNULL_END
