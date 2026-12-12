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

#pragma once

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>
#import <diamond/foundation/subtypes.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/types_generated.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

@class DETypeInfo;

// Typedef the engine Type enum to an editor DEValueType.
typedef diamond::engine::Type DEValueType;

// Typedef the engine Subtype enums to editor
typedef diamond::engine::SubtypeFloat DEValueSubtypeFloat;
typedef diamond::engine::SubtypeInteger DEValueSubtypeInteger;
typedef diamond::engine::SubtypeString DEValueSubtypeString;
typedef diamond::engine::SubtypeBool DEValueSubtypeBool;
typedef diamond::engine::SubtypeUnstructured DEValueSubtypeUnstructured;
typedef diamond::engine::SubtypePatchIndexPath DEValueSubtypePatchIndexPath;
typedef diamond::engine::SubtypeColor DEValueSubtypeColor;

#pragma mark - Protocol

/// Classes that can be a given type/subtype can implement this to have easy checks.
@protocol DEValueTypeProvider <NSObject>

/// Returns whether the type info represents an enumeration.
- (BOOL)isEnum;

/// Returns whether the type info represents a layer identifier.
- (BOOL)isLayerID;

/// Returns whether the type info represents a pulse.
- (BOOL)isPulse;

/// Returns whether the item *can* refer to one or more resources.
- (BOOL)isAbleToReferenceResources;

@end

#pragma mark -

// Define Diamond types in terms of c types
typedef diamond::engine::Float DEFloat;
typedef diamond::engine::FloatVec2 DEFloatVec2;
typedef diamond::engine::FloatVec3 DEFloatVec3;
typedef diamond::engine::FloatVec4 DEFloatVec4;
typedef diamond::engine::Integer DEInteger;
typedef diamond::engine::Bool DEBool;
typedef diamond::engine::ID DEOpaque;

D_EXTERN const DEOpaque DEOpaqueInvalid;

D_EXTERN bool DEValueTypeIsFloat(const DEValueType t);

D_EXTERN bool DEValueTypeIsVector(DEValueType t);

D_EXTERN DEValueType DEValueTypeFromString(NSString *string);

D_EXTERN NSDictionary<NSString *, DETypeInfo *> *DEAllValueTypesByName();

typedef union {
  // One of these is valid
  DEValueSubtypeFloat floatSubtype;
  DEValueSubtypeInteger integerSubtype;
  DEValueSubtypeBool boolSubtype;
  DEValueSubtypeUnstructured unstructuredSubtype;
  DEValueSubtypeString stringSubtype;
  DEValueSubtypePatchIndexPath patchIndexPathSubtype;
  DEValueSubtypeColor colorSubtype;
  diamond::engine::Subtype raw;
} DEValueSubtype;

#pragma mark - Checks

/// Whether the type and subtype represent an enum.
D_EXTERN BOOL DEValueTypeIsEnum(DEValueType t, DEValueSubtype subtype);

/// Whether the type and subtype represent a position enum type.
D_EXTERN BOOL DEValueTypeIsPositionType(DEValueType t, DEValueSubtype subtype);

/// Whether the type and subtype represent a layer identifier.
D_EXTERN BOOL DEValueTypeIsLayerID(DEValueType type, DEValueSubtype subtype);

/// Whether the type and subtype represent a pulse.
D_EXTERN BOOL DEValueTypeIsPulse(DEValueType type, DEValueSubtype subtype);

/// Whether the type and subtype represent a connection.
D_EXTERN BOOL DEValueTypeIsConnection(DEValueType type, DEValueSubtype subtype);

/// Whether the type and subtype represent a solid-only color.
D_EXTERN BOOL DEValueTypeIsSolidOnlyColor(DEValueType type, DEValueSubtype subtype);

#pragma mark - Helpers

D_EXTERN BOOL DEValueTypeSupportsMinAndMax(const DEValueType t, const DEValueSubtype subtype);

D_EXTERN DEValueSubtype DEValueSubtypeFromString(NSString *string);

D_EXTERN BOOL DEValueSubtypeIsGeneric(DEValueSubtype subtype);

D_EXTERN BOOL DEValueSubtypesAreEqual(DEValueSubtype a, DEValueSubtype b);

D_EXTERN NSString *_Nullable NSStringFromDEValueType(DEValueType t, DEValueSubtype s);

// This allows us to map certain deprecated types to their new type before we check for comparisons
// If there are no matches the original typeInfo parameter is returned so this can be safely called on everything
D_EXTERN DETypeInfo *DETypeInfoForLegacyTypeInfo(DETypeInfo *typeInfo);

D_EXTERN NSUInteger DEValueTypeNumberOfComponents(DEValueType type);

D_EXTERN bool DEValueTypeCanBindComponents(DEValueType t, DEValueSubtype s);

// Used by UI to avoid showing internal types to the external users
D_EXTERN bool DEVariantSupported(DEValueType type, DEValueSubtype subtype);

NS_ASSUME_NONNULL_END
