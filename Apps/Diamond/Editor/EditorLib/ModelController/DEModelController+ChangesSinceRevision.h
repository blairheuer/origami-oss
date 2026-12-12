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

#import <EditorLib/DECompositionChangesSinceRevision.h>
#import <EditorLib/DEDocumentStateAtRevision.h>
#import <EditorLib/DEModelController.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEModelController (ChangesSinceRevision)

/**
 How the composition and the static port values differ from the way they were at the revision, computed by comparing the
 state recorded in the change log with the current one. Main thread only.
 */
- (DECompositionChangesSinceRevision *)changesSinceRevision:(uint64_t)revision;

/// The document as it was at the revision, or nil when the change log no longer covers it (or it is newer than the
/// current revision). Main thread only.
- (nullable DEDocumentStateAtRevision *)documentStateAtRevision:(uint64_t)revision;

@end

NS_ASSUME_NONNULL_END
