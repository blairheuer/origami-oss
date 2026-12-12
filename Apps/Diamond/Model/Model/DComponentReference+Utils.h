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

#import <optional>

#import <Model/DComponentReference.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond::engine {
class ComponentReference;
}

/// JSON keys when mapping to/from dictionary representation.
/// Exposed here mostly for tests as this should be transparent to most callers.
NSString *const kDComponentReferenceJSONKeyMainUUID = @"mainUUID";
NSString *const kDComponentReferenceJSONKeySourceUUID = @"sourceUUID";
NSString *const kDComponentReferenceJSONKeyVersionUUID = @"versionUUID";
NSString *const kDComponentReferenceJSONKeyLegacyPrototype = @"legacyPrototype";

#pragma mark - DComponentReference

@interface DComponentReference (Utils)

/// Returns whether the given string appears to be a UUID.
+ (BOOL)appearsToBeUUID:(NSString *)candidateString;

#pragma mark - Upgrades

/// Whether a component with this component reference should be upgraded to another component
/// with the given component reference. If this returns std::nullopt, then there is not enough
/// information to determine and we should fallback to equality checks!
- (std::optional<BOOL>)shouldUpgradeToOtherComponentReference:(DComponentReference *)otherComponentReference;

#pragma mark - Classifications

/// Returns whether the component reference is empty.
/// @note Calls `ComponentReference::isEmpty()`.
- (BOOL)isEmpty;

/// Returns whether this is valid for a component main references.
/// @note Calls `ComponentReference::isValidComponentMainReference()`.
- (BOOL)isValidComponentMainReference;

/// Returns whether the component reference refers to a document component main.
/// @note Calls `ComponentReference::isDocumentComponentMain()`.
- (BOOL)isDocumentComponentMain;

/// Returns whether the component reference refers to a document component instance.
/// @note Calls `ComponentReference::isDocumentComponentInstance()`.
- (BOOL)isDocumentComponentInstance;

/// Returns whether this is a document component instance for the given document component main.
/// @note Calls `ComponentReference::isInstanceForDocumentComponentMain()`.
- (BOOL)isInstanceForDocumentComponentMain:(DComponentReference *)documentComponentMain;

/// Returns whether the component reference refers to an external component main or instance.
/// Note: We do not currently have a way to infer which it is, so if we need to, then we may
/// need to separately add a type.
/// @note Calls `ComponentReference::isExternalComponent()`.
- (BOOL)isExternalComponent;

/// Returns whether this is an external component instance for the given external component main.
/// Note that this basically checks that they are equal, but we don't need to encode that everywhere.
/// @note Calls `ComponentReference::isInstanceForExternalComponentMain()`.
- (BOOL)isInstanceForExternalComponentMain:(DComponentReference *)documentComponentMain;

/// Returns whether this is the same external component main as the given external component main.
/// Note that this checks if they are the same, just ignoring the version.
/// @note Calls `ComponentReference::isSameExternalComponentMain()`.
- (BOOL)isSameExternalComponentMain:(DComponentReference *)externalComponentMain;

#pragma mark - Constructors

/// Returns a component reference to use for a new document component main.
+ (instancetype)componentReferenceForNewDocumentComponentMain;

#pragma mark - Empty Constructors

/// Returns an empty component refererence that refers to nothing.
/// @note Use this when having to pass to something that is not actually a component to
/// convey meaning about why it is empty.
+ (instancetype)emptyBecauseNotAComponent;

/// Returns an empty component refererence that refers to nothing.
/// @note Use this when having a new document component that will have a component
/// reference created when it is first committed to the prototype.
+ (instancetype)emptyBecauseNewDocumentComponent;

/// Returns an empty component refererence that refers to nothing.
/// @note Use this when removing component references from components to be able
/// to compare them without including the component reference in the comparison.
+ (instancetype)emptyForComparingComponentsWithoutReferences;

/// Returns an empty component refererence that refers to nothing.
/// @note Use this when inserting a component from the library that does not have
/// a component reference. A component reference will be added on insertion for
/// this via the DComponentReferenceMigrator.
+ (instancetype)emptyForOldExternalComponentThatWillBeAddedOnInsertion;

/// Returns an empty component refererence that refers to nothing.
/// @note This is temporary while rolling this out and implementing functionality.
+ (instancetype)emptyButShouldBeComponentMain;

/// Returns an empty component refererence that refers to nothing.
/// @note This is temporary while rolling this out and implementing functionality.
+ (instancetype)emptyButShouldBeComponentInstance;

/// Returns an empty component refererence that refers to nothing.
/// @note This is temporary while rolling this out and implementing functionality.
+ (instancetype)emptyButNotSureWhatThisShouldBe;

#pragma mark - Objective-C/C++ Interoperability

/// Returns a ComponentReference object that represents this component reference.
- (diamond::engine::ComponentReference)toComponentReference;

/// Returns a component reference based on the provided ComponentReference.
+ (instancetype)fromComponentReference:(const diamond::engine::ComponentReference &)componentReference;

#pragma mark - JSON/Dictionary Representation

/// Returns a DComponentReference from a JSON representation generated by -toDictionaryRepresentation below.
+ (instancetype)fromDictionaryRepresentation:(nullable NSDictionary<NSString *, NSString *> *)dictionaryRepresentation;

/// Returns a JSON representation that can be read by -fromDictionaryRepresentation above. Nil if empty.
- (nullable NSDictionary<NSString *, NSString *> *)toDictionaryRepresentation;

@end

#pragma mark - DComponentReferenceMainUUID

@interface DComponentReferenceMainUUID (Utils)

/// Returns with empty UUID.
+ (instancetype)empty;

/// Returns whether the UUID is empty.
- (BOOL)isEmpty;

/// Returns a new generated UUID.
+ (instancetype)generate;

/// Returns with the specified UUID.
+ (instancetype)newWithUUID:(NSString *)UUID;

@end

#pragma mark - DComponentReferenceSourceUUID

@interface DComponentReferenceSourceUUID (Utils)

/// Returns with empty UUID.
+ (instancetype)empty;

/// Returns whether the UUID is empty.
- (BOOL)isEmpty;

/// Returns a new generated UUID.
+ (instancetype)generate;

/// Returns with the specified UUID.
+ (instancetype)newWithUUID:(NSString *)UUID;

@end

#pragma mark - DComponentReferenceVersionUUID

@interface DComponentReferenceVersionUUID (Utils)

/// Returns with empty UUID.
+ (instancetype)empty;

/// Returns whether the UUID is empty.
- (BOOL)isEmpty;

/// Returns a new generated UUID.
+ (instancetype)generate;

/// Returns with the specified UUID.
+ (instancetype)newWithUUID:(NSString *)UUID;

@end

#pragma mark - Custom Sources

NS_ASSUME_NONNULL_END
