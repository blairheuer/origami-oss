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

@class DEComponentStoreLibrary;
@protocol DEComponentStore;

NS_ASSUME_NONNULL_BEGIN

@protocol DEComponentStoreObserver <NSObject>

/**
 Called whenever the component store has updated available libraries. Considered to be
 updated whenever we get a result from the server that does not match the cached result.
 @param componentStore The component store.
 @param libaries The currently availalbe libraries.
 */
- (void)componentStore:(id<DEComponentStore>)componentStore
  didUpdateAllAvailableLibraries:(NSArray<DEComponentStoreLibrary *> *)libraries;

/**
 Called whenever the component store installs a library.
 @param componentStore The component store.
 @param libraryURLs The local file URLs of the libraries that were updated.
 */
- (void)componentStore:(id<DEComponentStore>)componentStore didInstallLibraryAtURL:(NSURL *)libraryURL;

/**
 Called whenever the component store updates already installed libraries.
 @param componentStore The component store.
 @param libraryURLs The local file URLs of the libraries that were updated.
 */
- (void)componentStore:(id<DEComponentStore>)componentStore
  didUpdateInstalledLibrariesAtURLs:(NSArray<NSURL *> *)libraryURLS;

@end

NS_ASSUME_NONNULL_END
